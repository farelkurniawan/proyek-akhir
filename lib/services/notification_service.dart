import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../config/app_config.dart';
import '../screens/race_hub/models/race_model.dart';
import '../screens/race_hub/race_detail_screen.dart';

// [FUNGSI]: Service manajemen notifikasi lokal dan penjadwalan alarm pengingat balapan
class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const String _channelId = 'race_reminder_channel_v2';
  static const String _channelName = 'Race Reminder';
  static const String _channelDesc = 'Pengingat balapan McLaren F1 Fan Hub';
  static const String _reminderBoxPrefix = 'race_reminder_';

  static GlobalKey<NavigatorState>? navigatorKey;

  // [FUNGSI]: Inisialisasi plugin notifikasi lokal, timezone lokal, channel Android, dan handler klik notifikasi
  static Future<void> init({GlobalKey<NavigatorState>? navKey}) async {
    if (kIsWeb) return;

    if (navKey != null) {
      navigatorKey = navKey;
    }

    try {
      tz.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const initSettings = InitializationSettings(android: androidInit);

      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: _onNotificationTap,
        onDidReceiveBackgroundNotificationResponse: _onBackgroundNotificationTap,
      );

      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

      const androidChannel = AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDesc,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );
      await androidImpl?.createNotificationChannel(androidChannel);

      await androidImpl?.requestNotificationsPermission();
      await androidImpl?.requestExactAlarmsPermission();
    } catch (e) {
      debugPrint('Notif init error: $e');
    }
  }

  // [FUNGSI]: Meminta izin runtime notifikasi dan izin alarm presisi (exact alarm) ke OS Android
  static Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    try {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final notifGranted = await androidImpl?.requestNotificationsPermission();
      await androidImpl?.requestExactAlarmsPermission();
      return notifGranted ?? true;
    } catch (e) {
      debugPrint('Error requestPermission: $e');
      return true;
    }
  }

  // [FUNGSI]: Memeriksa status apakah balapan seri tertentu sudah memiliki jadwal alarm di Hive
  static bool isReminderScheduled(String round) {
    try {
      if (Hive.isBoxOpen(AppConfig.localDataBox)) {
        final box = Hive.box(AppConfig.localDataBox);
        return box.get('$_reminderBoxPrefix$round', defaultValue: false) == true;
      }
    } catch (e) {
      debugPrint('Error check reminder status: $e');
    }
    return false;
  }

  // [FUNGSI]: Menyimpan atau menghapus penanda jadwal alarm balapan di Hive box
  static Future<void> setReminderScheduled(String round, bool scheduled) async {
    try {
      if (Hive.isBoxOpen(AppConfig.localDataBox)) {
        final box = Hive.box(AppConfig.localDataBox);
        if (scheduled) {
          await box.put('$_reminderBoxPrefix$round', true);
        } else {
          await box.delete('$_reminderBoxPrefix$round');
        }
      }
    } catch (e) {
      debugPrint('Error save reminder status: $e');
    }
  }

  static void _onNotificationTap(NotificationResponse response) {
    _handlePayload(response.payload);
  }

  @pragma('vm:entry-point')
  static void _onBackgroundNotificationTap(NotificationResponse response) {
    _handlePayload(response.payload);
  }

  // [FUNGSI]: Parsing payload JSON dari notifikasi dan navigasi langsung ke halaman detail balapan
  static void _handlePayload(String? payload) {
    if (payload == null) return;
    try {
      final Map<String, dynamic> data = jsonDecode(payload);

      final Race race = Race(
        round: data['round']?.toString() ?? '',
        raceName: data['raceName'] ?? '',
        circuitName: data['circuitName'] ?? '',
        locality: data['locality'] ?? '',
        country: data['country'] ?? '',
        date: data['date'] ?? '',
        time: data['time'] ?? '00:00:00Z',
        lat: (data['lat'] as num?)?.toDouble() ?? 0.0,
        lng: (data['lng'] as num?)?.toDouble() ?? 0.0,
      );

      // [FUNGSI]: Navigasi perpindahan halaman ke RaceDetailScreen menggunakan NavigatorKey global
      navigatorKey?.currentState?.push(
        MaterialPageRoute(builder: (_) => RaceDetailScreen(race: race)),
      );
    } catch (e) {
      debugPrint('Gagal parsing payload notifikasi: $e');
    }
  }

  // [UI]: Konfigurasi visual notifikasi Android: channel, prioritas tertinggi, suara, dan warna aksen oranye
  static const _androidDetails = AndroidNotificationDetails(
    _channelId,
    _channelName,
    channelDescription: _channelDesc,
    importance: Importance.max,
    priority: Priority.high,
    playSound: true,
    enableVibration: true,
    color: Color(0xFFFF8000), // <-- Warna aksen lampu notifikasi Android (Oranye Papaya Tim McLaren)
  );
  static const _notifDetails = NotificationDetails(android: _androidDetails);

  // [FUNGSI]: Menjadwalkan pengingat instan dalam 5 detik untuk keperluan demo dosen
  static Future<void> showIn5Seconds({required Race race}) async {
    if (kIsWeb) return;

    final String payload = jsonEncode({
      'round': race.round,
      'raceName': race.raceName,
      'circuitName': race.circuitName,
      'locality': race.locality,
      'country': race.country,
      'date': race.date,
      'time': race.time,
      'lat': race.lat,
      'lng': race.lng,
    });

    final int notifId = int.tryParse(race.round) ?? 1001; // <-- ID default notifikasi instan 5 detik

    try {
      final scheduledTime =
          tz.TZDateTime.now(tz.local).add(const Duration(seconds: 5)); // <-- Waktu jeda simulasi notifikasi demo (5 detik)

      await _plugin.zonedSchedule(
        id: notifId,
        title: '🏁 Balapan Segera Dimulai!',
        body: '${race.raceName} akan dimulai dalam 30 menit di ${race.circuitName}.',
        payload: payload,
        notificationDetails: _notifDetails,
        scheduledDate: scheduledTime,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
      debugPrint('⏰ Notif tes zonedSchedule 5 detik: ${race.raceName}');
    } catch (e) {
      debugPrint('Warning: zonedSchedule exact alarm gagal, mencoba mode inexact: $e');
      try {
        final scheduledTime =
            tz.TZDateTime.now(tz.local).add(const Duration(seconds: 5));
        await _plugin.zonedSchedule(
          id: notifId,
          title: '🏁 Balapan Segera Dimulai!',
          body: '${race.raceName} akan dimulai dalam 30 menit di ${race.circuitName}.',
          payload: payload,
          notificationDetails: _notifDetails,
          scheduledDate: scheduledTime,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      } catch (e2) {
        debugPrint('Warning: fallback zonedSchedule juga gagal: $e2');
      }
    }

    Future.delayed(const Duration(seconds: 5), () async {
      try {
        await _plugin.show(
          id: notifId,
          title: '🏁 Balapan Segera Dimulai!',
          body: '${race.raceName} akan dimulai dalam 30 menit di ${race.circuitName}.',
          payload: payload,
          notificationDetails: _notifDetails,
        );
        debugPrint('🔔 Notif 5s fail-safe berhasil ditampilkan');
      } catch (e) {
        debugPrint('Error fail-safe notif show: $e');
      }
    });
  }

  // [FUNGSI]: Menjadwalkan pengingat balapan mundur 30 menit sebelum waktu start Lights Out
  static Future<void> scheduleRaceReminder({required Race race}) async {
    if (kIsWeb) return;

    final String payload = jsonEncode({
      'round': race.round,
      'raceName': race.raceName,
      'circuitName': race.circuitName,
      'locality': race.locality,
      'country': race.country,
      'date': race.date,
      'time': race.time,
      'lat': race.lat,
      'lng': race.lng,
    });

    final int notifId = int.tryParse(race.round) ?? 0; // <-- ID default notifikasi balapan

    try {
      final String raceDateTimeString =
          '${race.date} ${race.time.replaceAll('Z', '')}';
      final DateTime dateTimeUTC = DateTime.parse(raceDateTimeString);
      final DateTime localTime = dateTimeUTC.toLocal();

      // [FUNGSI]: Mundurkan jadwal alarm 30 menit sebelum sesi balap dimulai
      final DateTime scheduledTime =
          localTime.subtract(const Duration(minutes: 30)); // <-- Selisih waktu alarm berbunyi sebelum balapan (30 menit)

      await setReminderScheduled(race.round, true);

      if (scheduledTime.isBefore(DateTime.now())) {
        debugPrint('⚠️ Jadwal balapan sudah lewat, status pengingat lokal tetap dicatat untuk demo.');
        return;
      }

      try {
        await _plugin.zonedSchedule(
          id: notifId,
          title: '🏁 Balapan Segera Dimulai!',
          body:
              '${race.raceName} akan dimulai dalam 30 menit di ${race.circuitName}.',
          payload: payload,
          notificationDetails: _notifDetails,
          scheduledDate: tz.TZDateTime.from(scheduledTime, tz.local),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
      } catch (e) {
        debugPrint('Warning: Exact alarm gagal, beralih ke inexact: $e');
        await _plugin.zonedSchedule(
          id: notifId,
          title: '🏁 Balapan Segera Dimulai!',
          body:
              '${race.raceName} akan dimulai dalam 30 menit di ${race.circuitName}.',
          payload: payload,
          notificationDetails: _notifDetails,
          scheduledDate: tz.TZDateTime.from(scheduledTime, tz.local),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }

      await setReminderScheduled(race.round, true);
      debugPrint('✅ Notif dijadwalkan untuk: $scheduledTime');
    } catch (e) {
      debugPrint('Gagal jadwalkan notif: $e');
    }
  }

  // [FUNGSI]: Membatalkan jadwal alarm notifikasi tertentu berdasarkan round ID balapan
  static Future<void> cancel(int id) async {
    if (kIsWeb) return;
    try {
      await _plugin.cancel(id: id);
      await setReminderScheduled(id.toString(), false);
      debugPrint('🔕 Notifikasi $id berhasil dibatalkan');
    } catch (e) {
      debugPrint('Gagal cancel notif: $e');
    }
  }

  // [FUNGSI]: Membatalkan seluruh jadwal alarm notifikasi balapan yang aktif
  static Future<void> cancelAll() async {
    if (kIsWeb) return;
    try {
      await _plugin.cancelAll();
      debugPrint('🔕 Semua notifikasi berhasil dibatalkan');
    } catch (e) {
      debugPrint('Gagal cancel all notif: $e');
    }
  }
}
