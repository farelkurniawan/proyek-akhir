import 'dart:math';
import 'package:geolocator/geolocator.dart';

// [FUNGSI]: Service penanganan GPS perangkat dan perhitungan jarak geolokasi
class LocationService {
  // [FUNGSI]: Memeriksa izin akses GPS dan membaca posisi koordinat lintang-bujur perangkat
  Future<Position?> getCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return null;
    }
    if (permission == LocationPermission.deniedForever) return null;

    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high, // <-- Tingkat akurasi pembacaan koordinat GPS
      ),
    );
  }

  // [FUNGSI]: Formula Haversine untuk kalkulasi jarak kelengkungan bumi antara dua koordinat (km)
  double distanceInKm(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371.0; // <-- Konstanta radius jari-jari bumi dalam kilometer (Haversine Formula)
    final dLat = _toRad(lat2 - lat1);
    final dLon = _toRad(lon2 - lon1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRad(lat1)) *
            cos(_toRad(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  // [FUNGSI]: Konversi nilai sudut derajat ke radian untuk rumus trigonometri
  double _toRad(double deg) => deg * pi / 180; // <-- Faktor konversi sudut derajat ke radian
}
