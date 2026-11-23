import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../config/app_config.dart';

class TimeZoneSelector extends StatefulWidget {
  final String selectedZone;
  final ValueChanged<String> onChanged;

  const TimeZoneSelector({
    super.key,
    required this.selectedZone,
    required this.onChanged,
  });

  // [FUNGSI]: Daftar zona waktu yang didukung serta selisih offset jam dari waktu UTC
  static const List<String> zones = ['WIB', 'WITA', 'WIT', 'London'];

  static const Map<String, String> labels = {
    'WIB': 'WIB',
    'WITA': 'WITA',
    'WIT': 'WIT',
    'London': 'London',
  };

  static const Map<String, int> offsets = {
    'WIB': 7, // <-- Selisih jam UTC untuk Waktu Indonesia Barat
    'WITA': 8, // <-- Selisih jam UTC untuk Waktu Indonesia Tengah
    'WIT': 9, // <-- Selisih jam UTC untuk Waktu Indonesia Timur
    'London': 0, // <-- Selisih jam UTC untuk kota London (GMT/UTC+0)
  };

  @override
  State<TimeZoneSelector> createState() => _TimeZoneSelectorState();
}

class _TimeZoneSelectorState extends State<TimeZoneSelector> {
  // [FUNGSI]: Timer 1 detik untuk memperbarui jam digital secara real-time
  late Timer _timer;
  DateTime _now = DateTime.now().toUtc();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) { // <-- Interval per detik update jam digital
      if (mounted) {
        setState(() => _now = DateTime.now().toUtc());
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  // [FUNGSI]: Menghitung dan memformat jam:menit:detik sesuai offset zona waktu
  String _formatTime(String zone) {
    final offset = TimeZoneSelector.offsets[zone] ?? 7;
    final converted = _now.add(Duration(hours: offset));
    return DateFormat('HH:mm:ss').format(converted);
  }

  @override
  Widget build(BuildContext context) {
    // [UI]: Baris pilihan zona waktu yang dibagi rata secara proporsional
    return Row(
      children: TimeZoneSelector.zones.map((zone) {
        final isSelected = widget.selectedZone == zone;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: GestureDetector(
              onTap: () => widget.onChanged(zone),
              // [UI]: Kartu tombol animasi pilihan zona waktu (oranye jika aktif)
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                    vertical: 10, horizontal: 4),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppConfig.papayaOrange // <-- Warna tombol saat zona waktu terpilih
                      : AppConfig.offWhite,
                  borderRadius:
                      BorderRadius.circular(AppConfig.radiusSmall),
                  border: Border.all(
                    color: isSelected
                        ? AppConfig.papayaOrange
                        : AppConfig.borderGrey,
                    width: isSelected ? 1.5 : 1,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: AppConfig.papayaOrange
                                .withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // [UI]: Label nama zona waktu
                    Text(
                      TimeZoneSelector.labels[zone] ?? zone,
                      style: TextStyle(
                        color: isSelected
                            ? Colors.black
                            : AppConfig.greyText,
                        fontSize: 10,
                        fontWeight: AppConfig.weightBold,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    // [UI]: Jam digital live dengan font monospace tebal
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _formatTime(zone),
                        style: TextStyle(
                          color: isSelected
                              ? Colors.black
                              : AppConfig.blackText,
                          fontSize: 13, // <-- Ukuran font jam digital real-time
                          fontWeight: AppConfig.weightBlack,
                          fontFamily: 'monospace',
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
