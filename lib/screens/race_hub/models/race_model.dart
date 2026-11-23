// [FUNGSI]: Model data representasi jadwal seri balapan Grand Prix Formula 1
class Race {
  final String round;
  final String raceName;
  final String circuitName;
  final String locality;
  final String country;
  final String date;
  final String time;
  final double lat;
  final double lng;

  Race({
    required this.round,
    required this.raceName,
    required this.circuitName,
    required this.locality,
    required this.country,
    required this.date,
    required this.time,
    required this.lat,
    required this.lng,
  });

  // [FUNGSI]: Parsing data JSON respon dari F1 Ergast/Jolpica API menjadi objek Race
  factory Race.fromJson(Map<String, dynamic> json) {
    final circuit = json['Circuit'] ?? {};
    final location = circuit['Location'] ?? {};
    return Race(
      round: json['round']?.toString() ?? '',
      raceName: json['raceName'] ?? 'Unknown GP', // <-- Fallback teks default jika nama balapan null
      circuitName: circuit['circuitName'] ?? 'Unknown Circuit', // <-- Fallback teks sirkuit default
      locality: location['locality'] ?? '',
      country: location['country'] ?? '',
      date: json['date'] ?? '',
      time: json['time'] ?? '00:00:00Z', // <-- Fallback default jam mulai UTC jika kosong
      lat: double.tryParse(location['lat']?.toString() ?? '0') ?? 0, // <-- Default latitude koordinat 0 jika gagal
      lng: double.tryParse(location['long']?.toString() ?? '0') ?? 0, // <-- Default longitude koordinat 0 jika gagal
    );
  }

  // [FUNGSI]: Serialisasi data objek Race ke struktur Map untuk disimpan di Hive
  Map<String, dynamic> toMap() => {
        'round': round,
        'raceName': raceName,
        'circuitName': circuitName,
        'locality': locality,
        'country': country,
        'date': date,
        'time': time,
        'lat': lat,
        'lng': lng,
      };

  // [FUNGSI]: Deserialisasi data Map dari cache lokal Hive kembali menjadi objek Race
  factory Race.fromMap(Map<dynamic, dynamic> map) => Race(
        round: map['round']?.toString() ?? '',
        raceName: map['raceName']?.toString() ?? '',
        circuitName: map['circuitName']?.toString() ?? '',
        locality: map['locality']?.toString() ?? '',
        country: map['country']?.toString() ?? '',
        date: map['date']?.toString() ?? '',
        time: map['time']?.toString() ?? '',
        lat: double.tryParse(map['lat']?.toString() ?? '0') ?? 0,
        lng: double.tryParse(map['lng']?.toString() ?? '0') ?? 0,
      );
}
