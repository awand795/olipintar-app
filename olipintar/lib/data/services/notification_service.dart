import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    tz.initializeTimeZones();
    
    const AndroidInitializationSettings androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings settings = InitializationSettings(android: androidSettings);

    await _notificationsPlugin.initialize(
      settings,
      onDidReceiveNotificationResponse: (details) {
        // Handle notification click
      },
    );

    // Create channel for Android 8.0+
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'oil_change_reminders',
      'Pengingat Ganti Oli',
      description: 'Notifikasi untuk jadwal ganti oli kendaraan Anda',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

    await _notificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  Future<void> showInstantNotification(String title, String body) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'oil_change_reminders',
      'Pengingat Ganti Oli',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    const NotificationDetails details = NotificationDetails(android: androidDetails);
    await _notificationsPlugin.show(0, title, body, details);
  }

  Future<void> scheduleOilChangeReminder(String vehicleName, int kmLeft) async {
    // This is for simple time-based, but usually oil is odometer based.
    // However, we can show a notification when they hit a certain threshold in the app logic.
    await showInstantNotification(
      '⚠️ Waktunya Cek Oli!',
      'Kendaraan $vehicleName Anda perlu ganti oli dalam $kmLeft KM lagi.',
    );
  }
}
