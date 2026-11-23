import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../../config/app_config.dart';
import '../../services/auth_service.dart';

class MclReflexGameWidget extends StatefulWidget {
  final String userId;
  final String username;

  const MclReflexGameWidget({
    super.key,
    this.userId = '',
    this.username = 'Driver',
  });

  @override
  State<MclReflexGameWidget> createState() => _MclReflexGameWidgetState();
}

// [FUNGSI]: Model representasi objek rintangan bahaya dan item poin boost di lintasan
class _TrackObject {
  final int laneIndex;
  final double x;
  double y;
  final bool isBoost;

  _TrackObject({
    required this.laneIndex,
    required this.x,
    required this.y,
    required this.isBoost,
  });
}

class _MclReflexGameWidgetState extends State<MclReflexGameWidget> {
  final Random _random = Random();

  // [FUNGSI]: Parameter konstanta fisika, posisi jalur (lane), degradasi ban, dan kecepatan game
  static const List<double> _lanePositions = [-0.62, 0.0, 0.62]; // <-- Koordinat horizontal 3 jalur lintasan
  static const double _pitWarningThreshold = 30.0; // <-- Batas persentase peringatan ban aus (30%)
  static const double _tireDrainPerFrame = 0.14; // <-- Kecepatan degradasi ban per frame
  static const double _maxPitStopSeconds = 10.0; // <-- Batas waktu maksimal pit stop (detik)

  static const double _minObjectSpeed = 0.0090; // <-- Kecepatan awal rintangan
  static const double _maxObjectSpeed = 0.0180; // <-- Kecepatan batas maksimal rintangan
  static const double _speedAccelerationPerFrame = 0.0000025; // <-- Akselerasi pertambahan kecepatan per frame

  StreamSubscription<GyroscopeEvent>? _gyroSub;
  StreamSubscription<AccelerometerEvent>? _accelSub;
  Timer? _gameLoopTimer;
  Timer? _countdownTimer;

  DateTime? _lastGyroTime;

  String _activeUserId = '';

  bool _isCountingDown = false;
  bool _isResumingFromPit = false;
  int _startCountdown = 3; // <-- Hitungan mundur start balapan (detik)
  int _lastPitBonusEarned = 0;

  bool _isPlaying = false;
  bool _isInPitStop = false;
  bool _isGameOver = false;
  String _gameOverReason = '';

  double _rawTiltAngle = 0.0;
  double _targetCarX = 0.0;
  double _carX = 0.0;
  double _currentObjectSpeed = _minObjectSpeed;

  double _tireHealth = 100.0; // <-- Persentase awal kesehatan ban (100%)
  double _pitStopProgress = 0.0;
  double _pitStopRemainingSeconds = _maxPitStopSeconds;
  DateTime? _pitStopStartTime;
  DateTime? _lastShakeTime;

  int _score = 0;
  int _tickCounter = 0;
  int _highScore = 0;
  double _bestPitStopSeconds = 0.0;
  int _completedPitStops = 0;

  final List<_TrackObject> _objects = [];

  // [FUNGSI]: Akses box Hive lokal untuk penyimpanan data rekor permainan
  Box get _localBox => Hive.box(AppConfig.localDataBox);

  String get _highScoreKey => 'game_highscore_$_activeUserId';
  String get _bestPitKey => 'game_bestpit_$_activeUserId';

  // [FUNGSI]: Kalkulasi konversi kecepatan virtual mobil ke satuan km/h
  int get _currentSpeedKmh {
    if (!_isPlaying || _isInPitStop || _isCountingDown) {
      return 0;
    }
    final double ratio = ((_currentObjectSpeed - _minObjectSpeed) /
            (_maxObjectSpeed - _minObjectSpeed))
        .clamp(0.0, 1.0);
    return (220 + (ratio * 130)).round();
  }

  bool get _isMaxSpeedReached =>
      _isPlaying &&
      !_isInPitStop &&
      !_isCountingDown &&
      _currentObjectSpeed >= _maxObjectSpeed;

  int get _secondsUntilPitStop {
    if (_tireHealth <= 0) return 0;
    final double seconds = _tireHealth / (_tireDrainPerFrame * 60.0);
    return seconds.ceil();
  }

  int get _currentPotentialPitBonus {
    final int speedBonus = (_pitStopRemainingSeconds * 30).round();
    return 100 + speedBonus;
  }

  @override
  void initState() {
    super.initState();
    // [FUNGSI]: Inisialisasi identitas user, load skor Hive, dan aktifkan sensor
    _initUserAndRecords();
    _startSensorListeners();
  }

  // [FUNGSI]: Ambil identitas user aktif dan rekor balapan dari local storage
  Future<void> _initUserAndRecords() async {
    String resolvedUserId = '';
    if (widget.userId.isNotEmpty) {
      resolvedUserId = widget.userId;
    } else {
      final user = await AuthService().getCurrentUser();
      final uid = user['user_id'] ?? '';
      resolvedUserId = uid.isNotEmpty ? uid : 'guest';
    }
    if (!mounted) return;
    setState(() {
      _activeUserId = resolvedUserId;
    });
    _loadUserGameRecords();
  }

  // [FUNGSI]: Ambil rekor skor tertinggi & waktu pit stop dari Hive box
  void _loadUserGameRecords() {
    final savedHigh = _localBox.get(_highScoreKey, defaultValue: 0) as int;
    final savedBestPit =
        (_localBox.get(_bestPitKey, defaultValue: 0.0) as num).toDouble();
    setState(() {
      _highScore = savedHigh;
      _bestPitStopSeconds = savedBestPit;
    });
  }

  // [FUNGSI]: Simpan skor tertinggi baru dan waktu pit stop tercepat ke Hive
  Future<void> _saveUserGameRecords() async {
    if (_score > _highScore) {
      _highScore = _score;
      await _localBox.put(_highScoreKey, _highScore);
    }

    if (_bestPitStopSeconds > 0) {
      final currentSavedPit =
          (_localBox.get(_bestPitKey, defaultValue: 0.0) as num).toDouble();
      if (currentSavedPit == 0.0 || _bestPitStopSeconds < currentSavedPit) {
        await _localBox.put(_bestPitKey, _bestPitStopSeconds);
      }
    }
  }

  // [FUNGSI]: Listener stream sensor Giroskop (belok mobil) & Akselerometer (guncangan pit stop)
  void _startSensorListeners() {
    // [FUNGSI]: Membaca rotasi sumbu Z giroskop untuk mengendalikan posisi kemudi mobil
    _gyroSub = gyroscopeEventStream(
      samplingPeriod: SensorInterval.gameInterval,
    ).listen((GyroscopeEvent event) {
      if (!mounted) return;
      final now = DateTime.now();
      final double dt = _lastGyroTime != null
          ? (now.difference(_lastGyroTime!).inMicroseconds / 1000000.0)
              .clamp(0.001, 0.05)
          : 0.02;
      _lastGyroTime = now;

      if (_isPlaying && !_isInPitStop && !_isCountingDown) {
        final double steerRate = (-event.z).abs() < 0.025 ? 0.0 : -event.z;
        _rawTiltAngle += steerRate * dt * 3.0;
        _rawTiltAngle = _rawTiltAngle.clamp(-0.65, 0.65);
        _targetCarX = _rawTiltAngle;
      }
    });

    // [FUNGSI]: Membaca getaran akselerometer (guncangan fisik HP saat mode pit stop)
    _accelSub = accelerometerEventStream(
      samplingPeriod: SensorInterval.gameInterval,
    ).listen((AccelerometerEvent event) {
      if (!mounted) return;
      if (_isPlaying && _isInPitStop && !_isCountingDown) {
        final double magnitude = sqrt(
          event.x * event.x + event.y * event.y + event.z * event.z,
        );
        if (magnitude > 14.2) { // <-- Ambang batas sensitivitas guncangan (shake) HP
          final now = DateTime.now();
          if (_lastShakeTime == null ||
              now.difference(_lastShakeTime!).inMilliseconds > 110) {
            _lastShakeTime = now;
            _advancePitStopProgress();
          }
        }
      }
    });
  }

  // [FUNGSI]: Reset posisi mobil ke titik tengah lintasan
  void _recenterCar() {
    _rawTiltAngle = 0.0;
    _targetCarX = 0.0;
    _carX = 0.0;
    _lastGyroTime = DateTime.now();
  }

  // [FUNGSI]: Memulai hitung mundur start balapan (3 detik)
  void _initiateStartCountdown() {
    _gameLoopTimer?.cancel();
    _countdownTimer?.cancel();

    setState(() {
      _isCountingDown = true;
      _isResumingFromPit = false;
      _startCountdown = 3;
      _isPlaying = false;
      _isInPitStop = false;
      _isGameOver = false;
      _gameOverReason = '';
      _recenterCar();
      _currentObjectSpeed = _minObjectSpeed;
      _tireHealth = 100.0;
      _pitStopProgress = 0.0;
      _pitStopRemainingSeconds = _maxPitStopSeconds;
      _score = 0;
      _tickCounter = 0;
      _completedPitStops = 0;
      _objects.clear();
    });

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_startCountdown > 1) {
        setState(() => _startCountdown--);
      } else {
        timer.cancel();
        _beginActiveRace();
      }
    });
  }

  // [FUNGSI]: Memulai jalannya balapan aktif dan menyalakan loop game 60 FPS
  void _beginActiveRace() {
    setState(() {
      _isCountingDown = false;
      _isResumingFromPit = false;
      _isPlaying = true;
      _recenterCar();
    });

    _gameLoopTimer = Timer.periodic(const Duration(milliseconds: 16), (_) {
      _updateGameLoop();
    });
  }

  // [FUNGSI]: Hitung mundur sebelum kembali ke lintasan setelah selesai pit stop
  void _startPostPitStopCountdown() {
    _countdownTimer?.cancel();

    setState(() {
      _isInPitStop = false;
      _isCountingDown = true;
      _isResumingFromPit = true;
      _startCountdown = 3;
      _recenterCar();
    });

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || !_isPlaying) {
        timer.cancel();
        return;
      }
      if (_startCountdown > 1) {
        setState(() => _startCountdown--);
      } else {
        timer.cancel();
        setState(() {
          _isCountingDown = false;
          _isResumingFromPit = false;
          _recenterCar();
        });
      }
    });
  }

  // [FUNGSI]: Game loop utama: pergerakan rintangan, deteksi benturan, dan degradasi ban
  void _updateGameLoop() {
    if (!_isPlaying || _isCountingDown) return;

    if (_isInPitStop) {
      if (_pitStopStartTime == null) return;
      final double elapsedSeconds =
          DateTime.now().difference(_pitStopStartTime!).inMilliseconds / 1000.0;
      final double remaining = _maxPitStopSeconds - elapsedSeconds;

      if (remaining <= 0) {
        _pitStopRemainingSeconds = 0.0;
        _triggerGameOver(reason: 'Waktu Pit Stop Habis (>10s)');
      } else {
        setState(() => _pitStopRemainingSeconds = remaining);
      }
      return;
    }

    setState(() {
      _tickCounter++;

      if (_currentObjectSpeed < _maxObjectSpeed) {
        _currentObjectSpeed = (_currentObjectSpeed + _speedAccelerationPerFrame)
            .clamp(_minObjectSpeed, _maxObjectSpeed);
      }

      final double diff = _targetCarX - _carX;
      _carX += diff * 0.36;

      if (_tickCounter % 3 == 0) {
        _score += 1;
      }
      _tireHealth -= _tireDrainPerFrame;

      if (_tireHealth <= 0) {
        _tireHealth = 0;
        _enterPitStopMode();
        return;
      }

      if (_tireHealth > 8.0) {
        _spawnStructuredWaveIfReady();
      }

      // [FUNGSI]: Deteksi tabrakan fisik antara mobil dan rintangan / boost item
      for (int i = _objects.length - 1; i >= 0; i--) {
        final obj = _objects[i];
        obj.y += _currentObjectSpeed;

        final bool verticalHit = (obj.y >= 0.71 && obj.y <= 0.85);
        final bool horizontalHit = (obj.x - _carX).abs() < 0.22;

        if (verticalHit && horizontalHit) {
          if (obj.isBoost) {
            _score += 50;
            _objects.removeAt(i);
            continue;
          } else {
            _triggerGameOver(reason: 'Menabrak Rintangan di Lintasan');
            return;
          }
        }

        if (obj.y > 1.15) {
          _objects.removeAt(i);
        }
      }
    });
  }

  // [FUNGSI]: Generator spawn rintangan dan item bonus pada jalur acak
  void _spawnStructuredWaveIfReady() {
    final double speedRatio = ((_currentObjectSpeed - _minObjectSpeed) /
            (_maxObjectSpeed - _minObjectSpeed))
        .clamp(0.0, 1.0);
    final double adaptiveMinGap = 0.28 + (speedRatio * 0.06);

    if (_objects.isNotEmpty) {
      double highestY = 1.0;
      for (final obj in _objects) {
        if (obj.y < highestY) highestY = obj.y;
      }
      if (highestY < adaptiveMinGap) return;
    }

    final List<int> lanes = [0, 1, 2]..shuffle(_random);
    final int obstacleCount = _random.nextDouble() < 0.65 ? 1 : 2;

    for (int i = 0; i < obstacleCount; i++) {
      final int laneIdx = lanes[i];
      _objects.add(
        _TrackObject(
          laneIndex: laneIdx,
          x: _lanePositions[laneIdx],
          y: -0.12,
          isBoost: false,
        ),
      );
    }

    if (_random.nextDouble() < 0.35) {
      final int freeLaneIdx = lanes[2];
      _objects.add(
        _TrackObject(
          laneIndex: freeLaneIdx,
          x: _lanePositions[freeLaneIdx],
          y: -0.12,
          isBoost: true,
        ),
      );
    }
  }

  // [FUNGSI]: Transisi masuk ke status Pit Stop saat kondisi ban habis (0%)
  void _enterPitStopMode() {
    setState(() {
      _isInPitStop = true;
      _pitStopProgress = 0.0;
      _pitStopRemainingSeconds = _maxPitStopSeconds;
      _pitStopStartTime = DateTime.now();
      _objects.clear();
      _recenterCar();
    });
  }

  // [FUNGSI]: Progres penggantian ban dari pembacaan getaran sensor akselerometer
  void _advancePitStopProgress() {
    if (!_isInPitStop) return;
    setState(() {
      _pitStopProgress += 12.5; // <-- Penambahan progres per guncangan (12.5% = butuh 8x guncang)
      if (_pitStopProgress >= 100.0) {
        _pitStopProgress = 100.0;
        _completePitStop();
      }
    });
  }

  // [FUNGSI]: Selesai ganti ban di pit, hitung skor bonus dan pulihkan ban ke 100%
  void _completePitStop() {
    final double durationSec = _pitStopStartTime != null
        ? (DateTime.now().difference(_pitStopStartTime!).inMilliseconds /
                1000.0)
            .clamp(0.1, _maxPitStopSeconds)
        : 3.0;

    final double remainingSec =
        (_maxPitStopSeconds - durationSec).clamp(0.0, _maxPitStopSeconds);
    final int dynamicBonusPoints = 100 + (remainingSec * 30).round();

    setState(() {
      _tireHealth = 100.0;
      _completedPitStops += 1;
      _score += dynamicBonusPoints;
      _lastPitBonusEarned = dynamicBonusPoints;

      if (_bestPitStopSeconds == 0.0 || durationSec < _bestPitStopSeconds) {
        _bestPitStopSeconds = double.parse(durationSec.toStringAsFixed(2));
      }
    });

    _saveUserGameRecords();
    _startPostPitStopCountdown();
  }

  // [FUNGSI]: Penanganan Game Over saat menabrak rintangan atau kehabisan waktu pit stop
  void _triggerGameOver({required String reason}) {
    _gameLoopTimer?.cancel();
    _countdownTimer?.cancel();
    setState(() {
      _isCountingDown = false;
      _isResumingFromPit = false;
      _isPlaying = false;
      _isInPitStop = false;
      _isGameOver = true;
      _gameOverReason = reason;
    });
    _saveUserGameRecords();
  }

  @override
  void dispose() {
    _gameLoopTimer?.cancel();
    _countdownTimer?.cancel();
    _gyroSub?.cancel();
    _accelSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool showPitWarning = _isPlaying &&
        !_isInPitStop &&
        !_isCountingDown &&
        _tireHealth <= _pitWarningThreshold &&
        _tireHealth > 0;

    // [UI]: Wrapper container halaman game refleks balap
    return Container(
      color: AppConfig.pureWhite,
      child: Column(
        children: [
          // [UI]: Panel HUD bagian atas layar (skor, speedometer, dan indikator ban)
          _buildMinimalistTopHud(),

          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppConfig.radiusLarge),
                child: Stack(
                  children: [
                    // [UI]: Canvas lintasan balapan dengan marka aspal
                    _buildTrackCanvas(),
                    if (showPitWarning) _buildPrePitStopWarningBanner(),
                    if (_isPlaying && _isInPitStop) _buildPitStopOverlay(),
                    if (_isCountingDown) _buildStartCountdownOverlay(),
                    if (!_isPlaying && !_isCountingDown)
                      _buildStartOrGameOverOverlay(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // [UI]: HUD atas: chip skor oranye, indikator kecepatan km/h, dan progress bar ban
  Widget _buildMinimalistTopHud() {
    final Color tireColor = _tireHealth > 50
        ? AppConfig.success
        : _tireHealth > _pitWarningThreshold
            ? AppConfig.papayaOrange
            : AppConfig.error;

    final int displayedSpeed = _currentSpeedKmh;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppConfig.pureWhite,
        borderRadius: BorderRadius.circular(AppConfig.radiusLarge), // <-- Kelengkungan sudut panel HUD atas
        border: Border.all(color: AppConfig.borderGrey),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // [UI]: Badge skor poin saat ini
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppConfig.papayaOrange, // <-- Warna latar badge skor
                  borderRadius: BorderRadius.circular(AppConfig.radiusSmall),
                ),
                child: Text(
                  '$_score PTS',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: AppConfig.weightBlack,
                    color: AppConfig.pureWhite,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // [UI]: Badge kecepatan km/h mobil
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _isMaxSpeedReached
                      ? AppConfig.lightOrange
                      : AppConfig.offWhite,
                  borderRadius: BorderRadius.circular(AppConfig.radiusSmall),
                  border: Border.all(
                    color: _isMaxSpeedReached
                        ? AppConfig.papayaOrange
                        : AppConfig.borderGrey,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.speed,
                      size: 14,
                      color: _isMaxSpeedReached
                          ? AppConfig.papayaOrange
                          : AppConfig.blackText,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$displayedSpeed km/h',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: AppConfig.weightBold,
                        color: _isMaxSpeedReached
                            ? AppConfig.papayaOrange
                            : AppConfig.blackText,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              // [UI]: Rekor skor tertinggi dan waktu pit stop terbaik
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Best score: $_highScore Pts',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: AppConfig.weightBold,
                      color: AppConfig.greyText,
                    ),
                  ),
                  Text(
                    'Fastest pit stop: ${_bestPitStopSeconds > 0 ? "$_bestPitStopSeconds s" : "-"}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: AppConfig.weightBold,
                      color: AppConfig.greyText,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          // [UI]: Linear progress bar kondisi ban (hijau/oranye/merah)
          Row(
            children: [
              Icon(Icons.tire_repair, size: 15, color: tireColor),
              const SizedBox(width: 6),
              const Text(
                'Ban',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: AppConfig.weightSemiBold,
                  color: AppConfig.blackText,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: _tireHealth / 100.0,
                    minHeight: 7,
                    backgroundColor: AppConfig.lightGrey,
                    valueColor: AlwaysStoppedAnimation<Color>(tireColor),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${_tireHealth.toInt()}%',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: AppConfig.weightBold,
                  color: tireColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // [UI]: Banner peringatan darurat saat ban hampir habis (kedip merah)
  Widget _buildPrePitStopWarningBanner() {
    final bool isFlash = (_tickCounter ~/ 10) % 2 == 0;

    return Positioned(
      top: 12,
      left: 16,
      right: 16,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isFlash ? AppConfig.error : AppConfig.pureWhite,
          borderRadius: BorderRadius.circular(AppConfig.radiusMedium),
          border: Border.all(color: AppConfig.error, width: 1.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.warning_amber_rounded,
              size: 18,
              color: isFlash ? AppConfig.pureWhite : AppConfig.error,
            ),
            const SizedBox(width: 8),
            Text(
              'Ban Aus! Pit Stop dalam $_secondsUntilPitStop detik',
              style: TextStyle(
                fontSize: 12,
                fontWeight: AppConfig.weightBold,
                color: isFlash ? AppConfig.pureWhite : AppConfig.error,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // [UI]: Overlay countdown visual lampu start (3, 2, 1)
  Widget _buildStartCountdownOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.65),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 32),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          decoration: BoxDecoration(
            color: AppConfig.pureWhite,
            borderRadius: BorderRadius.circular(AppConfig.radiusLarge),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isResumingFromPit) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppConfig.lightOrange,
                    borderRadius: BorderRadius.circular(AppConfig.radiusSmall),
                  ),
                  child: Text(
                    'Pit Stop Selesai! +$_lastPitBonusEarned Pts',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: AppConfig.weightBold,
                      color: AppConfig.papayaDark,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Text(
                _isResumingFromPit ? 'KELUAR PIT LANE' : 'BERSIAP START',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: AppConfig.weightBold,
                  color: AppConfig.greyText,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 12),
              // [UI]: 3 Indikator lingkaran lampu start balapan F1
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (index) {
                  final bool isLit = (3 - _startCountdown) >= index;
                  final Color activeColor = _isResumingFromPit
                      ? AppConfig.success
                      : AppConfig.papayaOrange;
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isLit ? activeColor : AppConfig.lightGrey,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 12),
              Text(
                '$_startCountdown',
                style: const TextStyle(
                  fontSize: 48, // <-- Ukuran font angka hitung mundur start
                  fontWeight: AppConfig.weightBlack,
                  color: AppConfig.blackText,
                  height: 1.0,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Pegang ponsel lurus di tengah',
                style: TextStyle(
                  fontSize: 11,
                  color: AppConfig.greyText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // [UI]: Overlay interaktif pit stop: guncangkan ponsel untuk mengganti 4 ban
  Widget _buildPitStopOverlay() {
    final bool flDone = _pitStopProgress >= 25;
    final bool frDone = _pitStopProgress >= 50;
    final bool rlDone = _pitStopProgress >= 75;
    final bool rrDone = _pitStopProgress >= 100;
    final bool isUrgent = _pitStopRemainingSeconds <= 3.5;

    return Container(
      color: Colors.black.withValues(alpha: 0.70),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppConfig.pureWhite,
              borderRadius: BorderRadius.circular(AppConfig.radiusLarge),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isUrgent ? AppConfig.error : AppConfig.offWhite,
                        borderRadius:
                            BorderRadius.circular(AppConfig.radiusSmall),
                      ),
                      child: Text(
                        '⏱️ ${_pitStopRemainingSeconds.toStringAsFixed(1)}s',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: AppConfig.weightBold,
                          color: isUrgent
                              ? AppConfig.pureWhite
                              : AppConfig.blackText,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppConfig.lightOrange,
                        borderRadius:
                            BorderRadius.circular(AppConfig.radiusSmall),
                      ),
                      child: Text(
                        '+$_currentPotentialPitBonus Pts',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: AppConfig.weightBold,
                          color: AppConfig.papayaOrange,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Icon(
                  Icons.vibration,
                  size: 32,
                  color: AppConfig.papayaOrange,
                ),
                const SizedBox(height: 4),
                const Text(
                  'PIT STOP: GUNCANGKAN HP!',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: AppConfig.weightBlack,
                    color: AppConfig.blackText,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Ganti 4 ban sebelum waktu habis',
                  style: TextStyle(fontSize: 11, color: AppConfig.greyText),
                ),
                const SizedBox(height: 12),
                // [UI]: 4 Status chip ban (FL, FR, RL, RR)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildCompactTireChip('FL', flDone),
                    _buildCompactTireChip('FR', frDone),
                    _buildCompactTireChip('RL', rlDone),
                    _buildCompactTireChip('RR', rrDone),
                  ],
                ),
                const SizedBox(height: 12),
                // [UI]: Progress bar pergantian ban di pit stop
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: _pitStopProgress / 100.0,
                    minHeight: 8,
                    backgroundColor: AppConfig.lightGrey,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppConfig.success,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // [UI]: Chip status ban (FL/FR/RL/RR) saat pergantian di Pit Stop
  Widget _buildCompactTireChip(String code, bool isDone) {
    return Container(
      width: 54,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: isDone
            ? AppConfig.success.withValues(alpha: 0.12)
            : AppConfig.offWhite,
        borderRadius: BorderRadius.circular(AppConfig.radiusSmall),
        border: Border.all(
          color: isDone ? AppConfig.success : AppConfig.borderGrey,
        ),
      ),
      child: Column(
        children: [
          Icon(
            isDone ? Icons.check_circle : Icons.tire_repair,
            size: 16,
            color: isDone ? AppConfig.success : AppConfig.greyText,
          ),
          const SizedBox(height: 2),
          Text(
            code,
            style: TextStyle(
              fontSize: 11,
              fontWeight: AppConfig.weightBold,
              color: isDone ? AppConfig.success : AppConfig.blackText,
            ),
          ),
        ],
      ),
    );
  }

  // [UI]: Overlay menu Mulai Balapan / Game Over dengan rekap hasil balapan
  Widget _buildStartOrGameOverOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.65),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppConfig.pureWhite,
              borderRadius: BorderRadius.circular(AppConfig.radiusLarge),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _isGameOver
                        ? AppConfig.error.withValues(alpha: 0.1)
                        : AppConfig.lightOrange,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isGameOver ? Icons.flag : Icons.sports_esports_outlined,
                    size: 32,
                    color: _isGameOver
                        ? AppConfig.error
                        : AppConfig.papayaOrange,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _isGameOver ? 'BALAPAN SELESAI' : 'MCL REFLEX DRIVE',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: AppConfig.weightBlack,
                    color: AppConfig.blackText,
                  ),
                ),
                if (_isGameOver) ...[
                  const SizedBox(height: 4),
                  Text(
                    _gameOverReason,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppConfig.error,
                      fontWeight: AppConfig.weightSemiBold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  // [UI]: Box perolehan skor akhir
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppConfig.offWhite,
                      borderRadius:
                          BorderRadius.circular(AppConfig.radiusSmall),
                    ),
                    child: Text(
                      'Skor: $_score Pts  •  Pit Stop: $_completedPitStops',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: AppConfig.weightBold,
                        color: AppConfig.blackText,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                // [UI]: Petunjuk cara memiringkan HP untuk navigasi
                _buildMinimalRuleRow(
                  Icons.screen_rotation,
                  'Miringkan HP ke kiri/kanan untuk belok',
                ),
                const SizedBox(height: 8),
                // [UI]: Petunjuk cara mengguncangkan HP saat Pit Stop
                _buildMinimalRuleRow(
                  Icons.vibration,
                  'Guncangkan HP saat Pit Stop (ganti ban)',
                ),
                const SizedBox(height: 16),
                // [UI]: Tombol Mulai Balapan / Main Lagi
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppConfig.papayaOrange, // <-- Warna tombol aksi mulai/ulang balap
                      foregroundColor: AppConfig.pureWhite,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppConfig.radiusSmall),
                      ),
                    ),
                    onPressed: _initiateStartCountdown,
                    child: Text(
                      _isGameOver ? 'Main Lagi' : 'Mulai Balapan',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: AppConfig.weightBold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // [UI]: Baris info aturan kontrol game
  Widget _buildMinimalRuleRow(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppConfig.offWhite,
        borderRadius: BorderRadius.circular(AppConfig.radiusSmall),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppConfig.papayaOrange),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                color: AppConfig.blackText,
                fontWeight: AppConfig.weightSemiBold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // [UI]: Area visual lintasan aspal, marka lajur, rintangan, dan mobil McLaren
  Widget _buildTrackCanvas() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double trackWidth = constraints.maxWidth;
        final double trackHeight = constraints.maxHeight;

        final double carCenterX =
            ((_carX + 1.0) / 2.0) * (trackWidth - 32) + 16;
        final double carTopY = trackHeight * 0.74;

        return Container(
          width: double.infinity,
          height: double.infinity,
          color: AppConfig.anthraciteDark,
          child: Stack(
            children: [
              // [UI]: Kerb pembatas sisi kiri lintasan warna Papaya Orange
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 10, // <-- Lebar kerb pembatas lintasan
                child: Container(color: AppConfig.papayaOrange),
              ),
              // [UI]: Kerb pembatas sisi kanan lintasan warna Papaya Orange
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: 10,
                child: Container(color: AppConfig.papayaOrange),
              ),
              // [UI]: Garis marka pemisah lajur balap
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Container(width: 1.5, color: Colors.white12),
                  Container(width: 1.5, color: Colors.white12),
                ],
              ),
              // [UI]: Render objek rintangan (merah) dan item boost (hijau) di lintasan
              ..._objects.map((obj) {
                final double objCenterX =
                    ((obj.x + 1.0) / 2.0) * (trackWidth - 32) + 16;
                final double objTopY = obj.y * trackHeight;

                return Positioned(
                  left: objCenterX - 20,
                  top: objTopY,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: obj.isBoost
                          ? AppConfig.success.withValues(alpha: 0.25)
                          : AppConfig.error.withValues(alpha: 0.25),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: obj.isBoost ? AppConfig.success : AppConfig.error,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      obj.isBoost
                          ? Icons.emoji_events
                          : Icons.warning_amber_rounded,
                      color: obj.isBoost
                          ? Colors.amberAccent
                          : Colors.redAccent,
                      size: 22,
                    ),
                  ),
                );
              }),
              // [UI]: Render mobil balap McLaren dengan efek rotasi kemiringan belok
              Positioned(
                left: carCenterX - 22,
                top: carTopY,
                child: Transform.rotate(
                  angle: ((_targetCarX - _carX) * 0.40).clamp(-0.35, 0.35),
                  child: Container(
                    width: 44,
                    height: 58,
                    decoration: BoxDecoration(
                      color: AppConfig.papayaOrange, // <-- Warna bodi mobil balap McLaren
                      borderRadius:
                          BorderRadius.circular(AppConfig.radiusMedium),
                      border: Border.all(color: AppConfig.pureWhite, width: 2),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.navigation,
                          color: AppConfig.pureWhite,
                          size: 22,
                        ),
                        Text(
                          'CAR',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: AppConfig.weightBlack,
                            color: AppConfig.pureWhite,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
