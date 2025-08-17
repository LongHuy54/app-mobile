import 'dart:convert';
import 'package:app_t_shop/data/repositories/notification/notification_repository.dart';
import 'package:app_t_shop/features/shop/models/notification_model.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

// Background message handler
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Ensure Firebase is initialized
  // await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  
  if (kDebugMode) {
    print('Handling a background message: ${message.messageId}');
    print('Message data: ${message.data}');
    print('Message notification: ${message.notification?.title}');
  }

  // Save notification to database
  try {
    final userId = message.data['userId'];
    if (userId != null) {
      final notificationRepository = NotificationRepository.instance;
      await notificationRepository.createNotification(
        userId: userId,
        title: message.notification?.title ?? 'Thông báo mới',
        body: message.notification?.body ?? '',
        type: _getNotificationTypeFromData(message.data),
        data: message.data,
        imageUrl: message.notification?.android?.imageUrl,
      );
    }
  } catch (e) {
    if (kDebugMode) {
      print('Error saving background notification: $e');
    }
  }
}

// Helper function to determine notification type
NotificationType _getNotificationTypeFromData(Map<String, dynamic> data) {
  final type = data['type'] ?? 'system';
  switch (type) {
    case 'order':
      return NotificationType.order;
    case 'promotion':
      return NotificationType.promotion;
    case 'chat':
      return NotificationType.chat;
    case 'review':
      return NotificationType.review;
    default:
      return NotificationType.system;
  }
} 