import 'dart:convert';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class FirebaseNotificationService {
  static const String _projectId = 'apptshop-2da41'; // Project ID thực tế từ firebase_options.dart
  static final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  
  // Thay thế bằng Server Key thực tế từ Firebase Console
  static const String _serverKey = 'YOUR_FCM_SERVER_KEY_HERE'; // Thay bằng Server Key thực tế
  
  /// Khởi tạo local notifications
  static Future<void> initialize() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    
    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);
    
    await _localNotifications.initialize(initializationSettings);
  }
  
  /// Gửi notification trực tiếp qua Firebase Cloud Messaging
  static Future<bool> sendNotification({
    required String fcmToken,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      if (kDebugMode) {
        print('=== SENDING FCM NOTIFICATION ===');
        print('To Token: ${fcmToken.substring(0, 20)}...');
        print('Title: $title');
        print('Body: $body');
        print('Data: $data');
        print('================================');
      }

      // Gửi push notification qua FCM API
      if (_serverKey != 'YOUR_FCM_SERVER_KEY_HERE') {
        final response = await http.post(
          Uri.parse('https://fcm.googleapis.com/fcm/send'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'key=$_serverKey',
          },
          body: json.encode({
            'to': fcmToken,
            'notification': {
              'title': title,
              'body': body,
              'sound': 'default',
            },
            'data': data ?? {},
            'priority': 'high',
            'android': {
              'notification': {
                'sound': 'default',
                'channelId': 'default',
                'priority': 'high',
                'clickAction': 'FLUTTER_NOTIFICATION_CLICK',
              },
            },
          }),
        ).timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          final result = json.decode(response.body);
          if (kDebugMode) {
            print('FCM notification sent successfully: ${result['message_id']}');
          }
          return true;
        } else {
          if (kDebugMode) {
            print('Failed to send FCM notification: ${response.statusCode} - ${response.body}');
          }
        }
      }

      // Fallback: Hiển thị local notification nếu FCM thất bại hoặc chưa có Server Key
      await _showLocalNotification(title: title, body: body, data: data);
      
      if (kDebugMode) {
        print('Local notification sent successfully');
      }
      return true;
      
    } catch (e) {
      if (kDebugMode) {
        print('Error sending notification: $e');
      }
      
      // Fallback: Hiển thị local notification
      try {
        await _showLocalNotification(title: title, body: body, data: data);
        return true;
      } catch (localError) {
        if (kDebugMode) {
          print('Error sending local notification: $localError');
        }
        return false;
      }
    }
  }

  /// Hiển thị local notification
  static Future<void> _showLocalNotification({
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'default',
      'Default Channel',
      channelDescription: 'Default notification channel',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
    );

    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      platformChannelSpecifics,
      payload: data != null ? json.encode(data) : null,
    );
  }

  /// Gửi notification về đặt hàng thành công
  static Future<bool> sendOrderSuccessNotification({
    required String fcmToken,
    required String orderId,
    required String productName,
    required double totalAmount,
  }) async {
    final title = '🛒 Đặt hàng thành công!';
    final body = 'Bạn đã đặt thành công "$productName" với giá ${totalAmount.toStringAsFixed(0)}đ. Đơn hàng #$orderId sẽ được xử lý sớm nhất.';
    
    final data = {
      'orderId': orderId,
      'type': 'order',
      'status': 'created',
      'action': 'product_purchase',
      'totalAmount': totalAmount.toString(),
    };

    return await sendNotification(
      fcmToken: fcmToken,
      title: title,
      body: body,
      data: data,
    );
  }

  /// Gửi notification khi app đang mở (local notification)
  static Future<bool> sendInAppNotification({
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      await _showLocalNotification(title: title, body: body, data: data);
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Error sending in-app notification: $e');
      }
      return false;
    }
  }

  /// Gửi push notification khi app ở background/đã tắt
  static Future<bool> sendPushNotification({
    required String fcmToken,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    return await sendNotification(
      fcmToken: fcmToken,
      title: title,
      body: body,
      data: data,
    );
  }
} 