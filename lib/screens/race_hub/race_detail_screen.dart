import 'package:flutter/material.dart';
import '../../../config/app_config.dart';
import '../../utils/time_converter.dart';
import 'models/race_model.dart';

class RaceDetailScreen extends StatelessWidget {
  final Race race;

  const RaceDetailScreen({super.key, required this.race});

  @override
  Widget build(BuildContext context) {
    // [FUNGSI]: Konversi waktu UTC jadwal balapan ke zona waktu lokal WIB (offset +7 jam)
    final formattedTime = TimeConverter.convert(
      date: race.date,
      utcTime: race.time,
      offsetHours: 7, // <-- Nilai selisih jam konversi zona waktu (7 untuk WIB)
    );

    // [FUNGSI]: Dataset statis spesifikasi teknis sirkuit F1 (panjang, lap, jarak, dan URL denah)
    final Map<String, Map<String, String>> circuitData = {
      'Australian Grand Prix': {
        'length': '5.278 km', 'laps': '58', 'distance': '306.124 km', 'fastest': '1:19.813',
        'image': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackmelbournedetailed.webp',
      },
      'Chinese Grand Prix': {
        'length': '5.451 km', 'laps': '56', 'distance': '305.066 km', 'fastest': '1:32.238',
        'image': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackshanghaidetailed.webp',
      },
      'Japanese Grand Prix': {
        'length': '5.807 km', 'laps': '53', 'distance': '307.471 km', 'fastest': '1:30.983',
        'image': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026tracksuzukadetailed.webp',
      },
      'Miami Grand Prix': {
        'length': '5.412 km', 'laps': '57', 'distance': '308.326 km', 'fastest': '1:29.708',
        'image': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackmiamidetailed.webp',
      },
      'Canadian Grand Prix': {
        'length': '4.361 km', 'laps': '70', 'distance': '305.270 km', 'fastest': '1:13.078',
        'image': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackmontrealdetailed.webp',
      },
      'Monaco Grand Prix': {
        'length': '3.337 km', 'laps': '78', 'distance': '260.286 km', 'fastest': '1:12.909',
        'image': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackmontecarlodetailed.webp',
      },
      'Barcelona Grand Prix': {
        'length': '4.657 km', 'laps': '66', 'distance': '307.362 km', 'fastest': '1:16.330',
        'image': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackcatalunyadetailed.webp',
      },
      'Austrian Grand Prix': {
        'length': '4.318 km', 'laps': '71', 'distance': '306.452 km', 'fastest': '1:05.619',
        'image': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackspielbergdetailed.webp',
      },
      'British Grand Prix': {
        'length': '5.891 km', 'laps': '52', 'distance': '306.198 km', 'fastest': '1:27.097',
        'image': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026tracksilverstonedetailed.webp',
      },
      'Belgian Grand Prix': {
        'length': '7.004 km', 'laps': '44', 'distance': '308.052 km', 'fastest': '1:41.252',
        'image': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackspafrancorchampsdetailed.webp',
      },
      'Hungarian Grand Prix': {
        'length': '4.381 km', 'laps': '70', 'distance': '306.630 km', 'fastest': '1:16.627',
        'image': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackhungaroringdetailed.webp',
      },
      'Dutch Grand Prix': {
        'length': '4.259 km', 'laps': '72', 'distance': '306.648 km', 'fastest': '1:11.097',
        'image': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackzandvoortdetailed.webp',
      },
      'Italian Grand Prix': {
        'length': '5.793 km', 'laps': '53', 'distance': '306.720 km', 'fastest': '1:21.046',
        'image': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackmonzadetailed.webp',
      },
      'Spanish Grand Prix': {
        'length': '5.414 km', 'laps': '57', 'distance': '312.018 km', 'fastest': '1:17.500', 
        'image': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackmadringdetailed.webp',
      },
      'Azerbaijan Grand Prix': {
        'length': '6.003 km', 'laps': '51', 'distance': '306.049 km', 'fastest': '1:43.009',
        'image': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackbakudetailed.webp',
      },
      'Bahrain Grand Prix in Malaysia': {
        'length': '5.412 km', 'laps': '57', 'distance': '308.238 km', 'fastest': '1:31.447',
        'image': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackkualalumpurdetailed.webp',
      },
      'Singapore Grand Prix': {
        'length': '5.063 km', 'laps': '61', 'distance': '308.706 km', 'fastest': '1:35.867',
        'image': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026tracksingaporedetailed.webp',
      },
      'United States Grand Prix': {
        'length': '5.513 km', 'laps': '56', 'distance': '308.405 km', 'fastest': '1:36.169',
        'image': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackaustindetailed.webp',
      },
      'Mexico City Grand Prix': {
        'length': '4.304 km', 'laps': '71', 'distance': '305.354 km', 'fastest': '1:17.774',
        'image': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackmexicocitydetailed.webp',
      },
      'Brazilian Grand Prix': {
        'length': '4.309 km', 'laps': '71', 'distance': '305.879 km', 'fastest': '1:10.540',
        'image': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackinterlagosdetailed.webp',
      },
      'Las Vegas Grand Prix': {
        'length': '6.201 km', 'laps': '50', 'distance': '310.050 km', 'fastest': '1:35.490',
        'image': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026tracklasvegasdetailed.webp',
      },
      'Qatar Grand Prix': {
        'length': '5.419 km', 'laps': '57', 'distance': '308.611 km', 'fastest': '1:24.319',
        'image': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026tracklusaildetailed.webp',
      },
      'Abu Dhabi Grand Prix': {
        'length': '5.281 km', 'laps': '58', 'distance': '306.183 km', 'fastest': '1:26.103',
        'image': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackyasmarinacircuitdetailed.webp',
      },
    };

    final info = circuitData[race.raceName] ?? {
      'length': 'N/A', 'laps': 'N/A', 'distance': 'N/A', 'fastest': 'N/A',
      'image': '',
    };

    // [UI]: AppBar putih bersih dengan judul Detail Sirkuit
    return Scaffold(
      backgroundColor: AppConfig.pureWhite,
      appBar: AppBar(
        backgroundColor: AppConfig.pureWhite,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: const IconThemeData(color: AppConfig.blackText),
        title: const Text(
          'Detail Sirkuit',
          style: TextStyle(color: AppConfig.blackText, fontWeight: AppConfig.weightBlack),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // [UI]: Judul besar CIRCUIT dengan font weight black dan letter spacing
            const Text(
              'CIRCUIT',
              style: TextStyle(
                fontSize: 40, // <-- Ukuran font judul CIRCUIT
                fontWeight: FontWeight.w900,
                color: AppConfig.blackText,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 10),
            // [UI]: Nama seri Grand Prix F1
            Text(
              race.raceName,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: AppConfig.weightSemiBold,
                color: AppConfig.greyText,
              ),
            ),
            const SizedBox(height: 24),

            // [UI]: Container gambar visual peta denah sirkuit balap
            Container(
              height: 250,
              decoration: BoxDecoration(
                color: AppConfig.offWhite,
                borderRadius: BorderRadius.circular(AppConfig.radiusLarge), // <-- Sudut lengkungan box gambar
                border: Border.all(color: AppConfig.borderGrey),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppConfig.radiusLarge),
                child: info['image']!.isEmpty
                    ? const Center(child: Text('Layout tidak tersedia'))
                    : Image.network(
                        info['image']!,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Center(
                          child: Text('Gagal memuat layout sirkuit', style: TextStyle(color: AppConfig.greyText)),
                        ),
                      ),
              ),
            ),

            const SizedBox(height: 32),

            // [UI]: Metrik panjang sirkuit (Circuit Length)
            _buildInfoSection('Circuit Length', info['length']!),
            const Divider(color: AppConfig.borderGrey, thickness: 1, height: 32),

            // [UI]: Baris jumlah lap dan total jarak balapan
            Row(
              children: [
                Expanded(child: _buildInfoSection('Number of Laps', info['laps']!)),
                Expanded(child: _buildInfoSection('Race Distance', info['distance']!)),
              ],
            ),
            const Divider(color: AppConfig.borderGrey, thickness: 1, height: 32),

            // [UI]: Rekor lap tercepat (Fastest Lap Time)
            _buildInfoSection('Fastest Lap Time', info['fastest']!),

            const SizedBox(height: 40),

            // [UI]: Lokasi geografis dan tanggal mulai balapan
            _buildInfoSection('Location', '${race.locality}, ${race.country}'),
            const Divider(color: AppConfig.borderGrey, thickness: 1, height: 32),

            _buildInfoSection('Race Date (Lights Out WIB)', formattedTime),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // [UI]: Template kartu section penampil nama spesifikasi dan angka nilai statistik
  Widget _buildInfoSection(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: AppConfig.greyText, fontSize: 14)),
        const SizedBox(height: 8),
        Text(
          value, 
          style: const TextStyle(
            color: AppConfig.blackText,
            fontSize: 24, // <-- Ukuran angka nilai sirkuit
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}
