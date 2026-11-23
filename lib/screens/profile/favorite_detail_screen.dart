import 'package:flutter/material.dart';
import '../../config/app_config.dart';
import '../../utils/time_converter.dart';
import '../race_hub/models/race_model.dart';

class FavoriteDetailScreen extends StatelessWidget {
  final Race race;

  const FavoriteDetailScreen({super.key, required this.race});

  @override
  Widget build(BuildContext context) {
    // [FUNGSI]: Konversi waktu jadwal balapan ke zona waktu lokal WIB (offset +7 jam)
    final formattedTime = TimeConverter.convert(
      date: race.date,
      utcTime: race.time,
      offsetHours: 7, // <-- Nilai selisih jam konversi zona waktu (7 untuk WIB)
    );

    // [UI]: Scaffold layar Detail Balapan Favorit dengan warna latar off-white
    return Scaffold(
      backgroundColor: AppConfig.offWhite,
      // [UI]: AppBar dengan judul Detail Balapan font tebal
      appBar: AppBar(
        backgroundColor: AppConfig.offWhite,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppConfig.blackText),
        title: const Text(
          'Detail Balapan',
          style: TextStyle(
            color: AppConfig.blackText,
            fontWeight: AppConfig.weightBlack,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // [UI]: Kartu header informasi balapan (badge round, nama GP, dan lokasi negara)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppConfig.pureWhite,
                borderRadius: BorderRadius.circular(AppConfig.radiusLarge), // <-- Kelengkungan sudut kartu info balapan
                border: Border.all(color: AppConfig.borderGrey),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppConfig.papayaOrange,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'ROUND ${race.round}',
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 12,
                        fontWeight: AppConfig.weightBlack,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    race.raceName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppConfig.blackText,
                      fontSize: 24, // <-- Ukuran font nama balapan grand prix
                      fontWeight: AppConfig.weightBlack,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.location_on, color: AppConfig.papayaOrange, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        '${race.locality}, ${race.country}',
                        style: const TextStyle(
                          color: AppConfig.greyText,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // [UI]: Section judul informasi sirkuit
            const Text(
              'INFORMASI SIRKUIT',
              style: TextStyle(
                color: AppConfig.blackText,
                fontSize: 14,
                fontWeight: AppConfig.weightBold,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: AppConfig.pureWhite,
                borderRadius: BorderRadius.circular(AppConfig.radiusMedium),
                border: Border.all(color: AppConfig.borderGrey),
              ),
              child: Column(
                children: [
                  _buildInfoRow(
                    icon: Icons.sports_motorsports,
                    title: 'Nama Sirkuit',
                    value: race.circuitName,
                  ),
                  const Divider(height: 1, color: AppConfig.borderGrey),
                  _buildInfoRow(
                    icon: Icons.flag,
                    title: 'Waktu Lights Out (WIB)',
                    value: formattedTime,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // [UI]: Section judul koordinat geolokasi sirkuit
            const Text(
              'KOORDINAT LOKASI',
              style: TextStyle(
                color: AppConfig.blackText,
                fontSize: 14,
                fontWeight: AppConfig.weightBold,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppConfig.pureWhite,
                borderRadius: BorderRadius.circular(AppConfig.radiusMedium),
                border: Border.all(color: AppConfig.borderGrey),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildCoordinate('Latitude', race.lat.toStringAsFixed(4)),
                      _buildCoordinate('Longitude', race.lng.toStringAsFixed(4)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // [UI]: Tombol peta sirkuit dengan outline oranye
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(context)
                          ..clearSnackBars()
                          ..showSnackBar(
                            SnackBar(
                              content: const Text('Fitur peta akan dibuka di sini'),
                              duration: const Duration(seconds: 2),
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              margin: const EdgeInsets.all(16),
                            ),
                          );
                      },
                      icon: const Icon(Icons.map, color: AppConfig.papayaOrange),
                      label: const Text(
                        'Buka Peta Sirkuit',
                        style: TextStyle(color: AppConfig.papayaOrange, fontWeight: AppConfig.weightBold),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppConfig.papayaOrange), // <-- Warna garis tepi tombol peta
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppConfig.radiusSmall),
                        ),
                      ),
                    ),
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // [UI]: Baris penyaji detail nama sirkuit dan waktu mulai balapan
  Widget _buildInfoRow({required IconData icon, required String title, required String value}) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppConfig.lightOrange,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: AppConfig.papayaOrange, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: AppConfig.greyText, fontSize: 12),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppConfig.blackText,
                    fontSize: 14,
                    fontWeight: AppConfig.weightSemiBold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // [UI]: Widget penampil angka koordinat garis lintang dan bujur dengan font monospace
  Widget _buildCoordinate(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: AppConfig.greyText, fontSize: 12)), // <-- Gaya teks label koordinat
        const SizedBox(height: 4), // <-- Jarak vertikal label ke angka koordinat
        Text(
          value,
          style: const TextStyle(
            color: AppConfig.blackText, // <-- Warna teks nilai koordinat
            fontSize: 16, // <-- Ukuran font nilai koordinat
            fontWeight: AppConfig.weightBold, // <-- Ketebalan font nilai koordinat
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }
}
