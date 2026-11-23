import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../config/app_config.dart';
import '../../../../services/favorite_service.dart';
import '../../../../services/location_service.dart';
import '../../../../services/notification_service.dart';
import '../../../../utils/time_converter.dart';
import '../models/race_model.dart';
import 'time_zone_selector.dart';
import '../race_detail_screen.dart';

class RaceCard extends StatefulWidget {
  final Race race;
  final String timeZone;
  final String userId;

  const RaceCard({
    super.key,
    required this.race,
    required this.timeZone,
    required this.userId,
  });

  @override
  State<RaceCard> createState() => _RaceCardState();
}

class _RaceCardState extends State<RaceCard> {
  // [FUNGSI]: Service penanganan status favorit lokal Hive
  final FavoriteService _fav = FavoriteService();

  bool get _isFav => _fav.isFavorite(widget.race, widget.userId);
  bool get _isReminderSet => NotificationService.isReminderScheduled(widget.race.round);

  // [FUNGSI]: Toggle status simpan / hapus balapan dari daftar favorit lokal Hive
  Future<void> _toggleFav() async {
    await _fav.toggleFavorite(widget.race, widget.userId);

    setState(() {}); 

    if (!mounted) return;

    // [UI]: Feedback notifikasi SnackBar saat balapan ditambahkan/dihapus dari favorit
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(_isFav
              ? '⭐ ${widget.race.raceName} ditambahkan ke favorit'
              : '${widget.race.raceName} dihapus dari favorit'),
          backgroundColor: _isFav ? AppConfig.success : AppConfig.error, // <-- Warna background snackbar favorit
          duration: const Duration(seconds: 2), // <-- Durasi tampil notifikasi snackbar
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(16),
        ),
      );
  }

  // [FUNGSI]: Menjadwalkan alarm notifikasi pengingat balapan atau membatalkannya
  Future<void> _setReminder() async {
    final roundId = widget.race.round;
    final int notifId = int.tryParse(roundId) ?? 0;

    if (_isReminderSet) {
      await NotificationService.cancel(notifId);
      if (mounted) setState(() {});

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text('🔕 Pengingat ${widget.race.raceName} dibatalkan!'),
            backgroundColor: AppConfig.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(16),
          ),
        );
    } else {
      await NotificationService.requestPermission();
      await NotificationService.scheduleRaceReminder(race: widget.race);
      if (mounted) setState(() {});

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text('🔔 Pengingat ${widget.race.raceName} dipasang!'),
            backgroundColor: AppConfig.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.all(16),
          ),
        );
    }
  }

  // [FUNGSI]: Trigger notifikasi cepat demo dalam 5 detik untuk simulasi alarm
  Future<void> _testReminder5Seconds() async {
    await NotificationService.requestPermission();
    await NotificationService.showIn5Seconds(race: widget.race);

    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('🔔 Pengingat ${widget.race.raceName} dipasang!'),
          backgroundColor: AppConfig.success,
          behavior: SnackBarBehavior.floating,
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
          margin: const EdgeInsets.all(16),
        ),
      );
  }

  // [FUNGSI]: Membuka modal kalkulasi jarak GPS ke sirkuit dan markas McLaren MTC
  void _showDistance() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: _DistanceDialog(race: widget.race),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // [FUNGSI]: Konversi waktu jadwal balapan sesuai pilihan zona waktu yang aktif
    final offset = TimeZoneSelector.offsets[widget.timeZone] ?? 7; // <-- Fallback offset zona waktu jika key tidak ditemukan
    final formattedTime = TimeConverter.convert(
      date: widget.race.date,
      utcTime: widget.race.time,
      offsetHours: offset,
    );

    // [UI]: Kartu container balapan putih bersih dengan border radius besar dan shadow halus
    return GestureDetector(
      // [FUNGSI]: Navigasi perpindahan ke layar detail spesifikasi teknis sirkuit
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RaceDetailScreen(race: widget.race),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: AppConfig.pureWhite,
          borderRadius: BorderRadius.circular(AppConfig.radiusLarge), // <-- Lengkungan sudut kartu balapan
          border: Border.all(color: AppConfig.borderGrey),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 0),
              child: Row(
                children: [
                  // [UI]: Badge nomor putaran seri balapan (ROUND)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppConfig.papayaOrange, // <-- Warna badge putaran ronde balapan
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'ROUND ${widget.race.round}',
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 11,
                        fontWeight: AppConfig.weightBlack,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const Spacer(),
                  // [UI]: Tombol ikon bintang favorit
                  IconButton(
                    icon: Icon(
                      _isFav ? Icons.star : Icons.star_border,
                      color: AppConfig.papayaOrange,
                    ),
                    onPressed: _toggleFav,
                  ),
                ],
              ),
            ),
            // [UI]: Judul nama seri Grand Prix
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                widget.race.raceName,
                style: const TextStyle(
                  color: AppConfig.blackText,
                  fontSize: 18, // <-- Ukuran font nama balapan GP
                  fontWeight: AppConfig.weightBold,
                ),
              ),
            ),
            const SizedBox(height: 4),
            // [UI]: Nama sirkuit dan negara lokasi balapan
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Icon(Icons.location_on, color: AppConfig.papayaOrange, size: 16),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${widget.race.circuitName}, ${widget.race.locality}, ${widget.race.country}',
                      style: const TextStyle(
                        color: AppConfig.greyText,
                        fontSize: 13,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            // [UI]: Banner waktu balapan (Lights Out) sesuai zona waktu terpilih
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppConfig.offWhite,
                borderRadius: BorderRadius.circular(AppConfig.radiusSmall),
                border: Border.all(color: AppConfig.borderGrey),
              ),
              child: Row(
                children: [
                  const Icon(Icons.flag, color: AppConfig.papayaOrange, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Lights Out: $formattedTime',
                      style: const TextStyle(
                        color: AppConfig.blackText,
                        fontSize: 13,
                        fontWeight: AppConfig.weightSemiBold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // [UI]: Baris aksi tombol (Cek Jarak GPS, Pasang Alarm, Notifikasi Cepat)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _showDistance,
                          icon: const Icon(Icons.my_location, size: 16),
                          label: const Text('Jarak', style: TextStyle(fontSize: 12)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppConfig.papayaOrange,
                            side: const BorderSide(color: AppConfig.papayaOrange, width: 1.5),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppConfig.radiusSmall),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _setReminder,
                          icon: Icon(
                            _isReminderSet
                                ? Icons.notifications_off_outlined
                                : Icons.notifications_active,
                            size: 16,
                          ),
                          label: Text(
                            _isReminderSet ? 'Batal' : 'Ingatkan',
                            style: const TextStyle(fontSize: 12),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isReminderSet
                                ? AppConfig.offWhite
                                : AppConfig.papayaOrange, // <-- Warna tombol status pasang alarm
                            foregroundColor:
                                _isReminderSet ? AppConfig.error : Colors.black,
                            disabledBackgroundColor: AppConfig.lightGrey,
                            disabledForegroundColor: AppConfig.greyText,
                            elevation: 0,
                            side: _isReminderSet
                                ? const BorderSide(color: AppConfig.error, width: 1.2)
                                : null,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(AppConfig.radiusSmall),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // [UI]: Tombol cepat pengujian notifikasi 5 detik
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _testReminder5Seconds,
                      icon: const Icon(Icons.timer_outlined, size: 16),
                      label: const Text(
                        'Notifikasi Cepat',
                        style: TextStyle(fontSize: 12, fontWeight: AppConfig.weightSemiBold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppConfig.offWhite,
                        foregroundColor: AppConfig.blackText,
                        disabledBackgroundColor: AppConfig.lightGrey,
                        disabledForegroundColor: AppConfig.greyText,
                        elevation: 0,
                        side: const BorderSide(
                          color: AppConfig.papayaOrange,
                          width: 1.2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppConfig.radiusSmall),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DistanceDialog extends StatefulWidget {
  final Race race;
  const _DistanceDialog({required this.race});

  @override
  State<_DistanceDialog> createState() => _DistanceDialogState();
}

class _DistanceDialogState extends State<_DistanceDialog> {
  // [FUNGSI]: Service GPS untuk membaca posisi pengguna
  final LocationService _loc = LocationService();
  double? _distanceToCircuit;
  double? _distanceToMTC;
  bool _loading = true;
  bool _denied = false;

  @override
  void initState() {
    super.initState();
    // [FUNGSI]: Memulai perhitungan jarak saat dialog dibuka
    _calc();
  }

  // [FUNGSI]: Hitung jarak lintang-bujur ke sirkuit dan kantor pusat McLaren MTC
  Future<void> _calc() async {
    final pos = await _loc.getCurrentPosition();
    if (pos != null) {
      final dCircuit = _loc.distanceInKm(
        pos.latitude,
        pos.longitude,
        widget.race.lat,
        widget.race.lng,
      );
      final dMTC = _loc.distanceInKm(
        pos.latitude,
        pos.longitude,
        AppConfig.mtcLatitude,
        AppConfig.mtcLongitude,
      );
      if (!mounted) return;
      setState(() {
        _distanceToCircuit = dCircuit;
        _distanceToMTC = dMTC;
        _loading = false;
      });
    } else {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _denied = true;
      });
    }
  }

  // [FUNGSI]: Navigasi membuka aplikasi Google Maps eksternal menggunakan URL scheme
  Future<void> _searchOnGoogleMaps() async {
    final query = Uri.encodeComponent(
        '${widget.race.circuitName}, ${widget.race.locality}, ${widget.race.country}');
    final url = Uri.parse('https://www.google.com/maps/search/?api=1&query=$query');

    try {
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        if (mounted) {
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(
              SnackBar(
                content: const Text('Gagal membuka Google Maps'),
                duration: const Duration(seconds: 2),
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                margin: const EdgeInsets.all(16),
              ),
            );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text('Error: $e'),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              margin: const EdgeInsets.all(16),
            ),
          );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // [UI]: Dialog informasi jarak dengan latar putih dan radius besar
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppConfig.pureWhite,
        borderRadius: BorderRadius.circular(AppConfig.radiusLarge), // <-- Lengkungan border radius dialog
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.location_on, color: AppConfig.papayaOrange),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.race.circuitName,
                  style: const TextStyle(
                    color: AppConfig.blackText,
                    fontSize: 16,
                    fontWeight: AppConfig.weightBold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Center(
              child: CircularProgressIndicator(color: AppConfig.papayaOrange),
            )
          else if (_denied)
            const Text(
              'Izin lokasi ditolak. Aktifkan GPS untuk melihat jarak.',
              style: TextStyle(color: AppConfig.greyText),
            )
          else ...[
            _infoRow('Jarak ke Sirkuit',
                '${_distanceToCircuit!.toStringAsFixed(1)} km'),
            const SizedBox(height: 8),
            _infoRow('Jarak ke McLaren MTC',
                '${_distanceToMTC!.toStringAsFixed(1)} km'),
            const SizedBox(height: 8),
            _infoRow('Koordinat Sirkuit',
                '${widget.race.lat.toStringAsFixed(3)}, ${widget.race.lng.toStringAsFixed(3)}'),
          ],

          const SizedBox(height: 20),

          // [UI]: Tombol buka rute di Google Maps
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _searchOnGoogleMaps,
              icon: const Icon(Icons.map, size: 18, color: Colors.black),
              label: const Text(
                'Cari di Google Maps',
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: AppConfig.weightBold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppConfig.papayaOrange, // <-- Warna tombol aksi navigasi Google Maps
                padding: const EdgeInsets.symmetric(vertical: 12),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConfig.radiusMedium),
                ),
              ),
            ),
          ),

          const SizedBox(height: 8),

          // [UI]: Tombol tutup dialog
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Tutup',
                style: TextStyle(color: AppConfig.greyText),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // [UI]: Baris penyaji label dan angka jarak kilometer
  Widget _infoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppConfig.greyText)),
        Text(value,
            style: const TextStyle(
                color: AppConfig.blackText,
                fontWeight: AppConfig.weightBold)),
      ],
    );
  }
}
