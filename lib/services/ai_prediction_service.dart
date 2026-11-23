import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// [FUNGSI]: Service prediksi degradasi umur ban F1 menggunakan data telemetri Supabase
class AIPredictionService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // [FUNGSI]: Query data historis degradasi ban di Supabase dan hitung prediksi lap terdekat
  Future<int> predictTireLife(int trackTemp, String compound) async {
    try {
      // [FUNGSI]: Query data telemetri ban dari tabel database Supabase
      final response = await _supabase
          .from('tire_wear_data')
          .select('track_temp_celsius, predicted_laps')
          .eq('tire_compound', compound);

      if (response.isEmpty) return 0; // <-- Kembalikan 0 lap jika data query kosong

      int closestDiff = 999; // <-- Batas nilai selisih awal algoritma pencarian
      int predictedLaps = 15; // <-- Fallback default jumlah lap estimasi ban 

      // [FUNGSI]: Algoritma pencocokan jarak terdekat (Nearest Neighbor) antara suhu aktual dan data telemetri
      for (var row in response) {
        int histTemp = row['track_temp_celsius'];
        int diff = (histTemp - trackTemp).abs(); 

        if (diff < closestDiff) {
          closestDiff = diff;
          predictedLaps = row['predicted_laps'];
        }
      }

      return predictedLaps;
    } catch (e) {
      debugPrint('Error AI Predict: $e');
      return 0; // <-- Nilai default jumlah lap jika terjadi error
    }
  }
}
