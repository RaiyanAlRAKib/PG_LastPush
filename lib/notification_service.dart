import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Lets us show a banner when a push arrives while the app is open
/// (Android only shows the system notification when the app is in the
/// background or closed).
final GlobalKey<ScaffoldMessengerState> messengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// Push notifications are Android-only for now. Everything here quietly
/// does nothing on web (Chrome) so your normal dev workflow keeps working.
class NotificationService {
  static final SupabaseClient _client = Supabase.instance.client;

  static bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static String? _currentToken;
  static bool _listening = false;

  static Future<void> initFirebase() async {
    if (!_supported) return;
    try {
      await Firebase.initializeApp();
    } catch (e) {
      debugPrint('Firebase init failed: $e');
    }
  }

  /// Asks for permission, then saves this phone's push token against the
  /// logged-in user. Safe to call more than once.
  static Future<void> registerForCurrentUser() async {
    if (!_supported) return;
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;

      final token = await messaging.getToken();
      if (token == null) return;
      _currentToken = token;
      await _client.rpc('register_device_token', params: {'p_token': token});

      if (_listening) return;
      _listening = true;

      messaging.onTokenRefresh.listen((newToken) async {
        _currentToken = newToken;
        if (_client.auth.currentUser == null) return;
        try {
          await _client.rpc('register_device_token', params: {'p_token': newToken});
        } catch (_) {}
      });

      FirebaseMessaging.onMessage.listen((message) {
        final notification = message.notification;
        if (notification == null) return;
        messengerKey.currentState?.showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 6),
            content: Text(
              '${notification.title ?? ''}\n${notification.body ?? ''}'.trim(),
            ),
          ),
        );
      });
    } catch (e) {
      debugPrint('Push registration failed: $e');
    }
  }

  /// Called on logout so the next person using this phone doesn't get
  /// the previous user's reminders.
  static Future<void> unregisterCurrentDevice() async {
    final token = _currentToken;
    if (token == null) return;
    try {
      await _client.from('device_tokens').delete().eq('token', token);
    } catch (_) {}
    _currentToken = null;
  }
}