import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../config/app_config.dart';
import '../../screens/race_hub/models/race_model.dart';

// [FUNGSI]: Service HTTP Client untuk mengonsumsi REST API jadwal resmi balapan Formula 1
class F1ApiService {
  // [FUNGSI]: HTTP GET jadwal balapan musim berjalan dari Ergast / Jolpica API
  Future<List<Race>> fetchCurrentSeasonRaces() async {
    final url = Uri.parse(AppConfig.ergastF1ApiUrl);
    // [FUNGSI]: Eksekusi HTTP GET request dengan batas timeout 15 detik
    final response = await http.get(url).timeout(const Duration(seconds: 15)); // <-- Batas waktu tunggu koneksi API (15 detik)

    if (response.statusCode != 200) { // <-- Status kode respon berhasil (200 OK)
      throw Exception('Gagal memuat data F1 (${response.statusCode})');
    }

    final data = json.decode(response.body);
    final racesJson = data['MRData']['RaceTable']['Races'] as List;

    final races = racesJson.map((e) => Race.fromJson(e)).toList();

    // [FUNGSI]: Mengurutkan balapan secara kronologis dari tanggal terdekat
    races.sort((a, b) {
      final dateA = DateTime.tryParse(
        '${a.date}T${a.time.replaceAll("Z", "")}',
      ) ?? DateTime(2100); // <-- Fallback tahun jika parsing tanggal gagal
      final dateB = DateTime.tryParse(
        '${b.date}T${b.time.replaceAll("Z", "")}',
      ) ?? DateTime(2100);
      return dateA.compareTo(dateB);
    });

    return races;
  }
}
