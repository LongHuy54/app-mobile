import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:app_t_shop/utils/popups/loaders.dart';
import 'package:app_t_shop/utils/services/notification_service.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

class PushNotificationService extends GetxService {
  static PushNotificationService get instance => Get.find();
  
  final http.Client _httpClient = http.Client();
  
  // URL của FCM server (thay đổi theo server của bạn)
  static const String _baseUrl = 'http://192.168.0.101:3001'; // IP của máy tính

  /// Gửi push notification đến một user
  Future<bool> sendNotificationToUser({
    required String userId,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      if (kDebugMode) {
        print('=== SENDING PUSH NOTIFICATION ===');
        print('To User: $userId');
        print('Title: $title');
        print('Body: $body');
        print('Data: $data');
        print('================================');
      }
      
      final response = await _httpClient.post(
        Uri.parse('$_baseUrl/api/notifications/send'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'userId': userId,
          'title': title,
          'body': body,
          'data': data ?? {},
        }),
      );
      
      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (kDebugMode) {
          print('Push notification sent successfully: ${result['messageId']}');
        }
        return true;
      } else {
        if (kDebugMode) {
          print('Failed to send push notification: ${response.statusCode} - ${response.body}');
        }
        return false;
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error sending push notification: $e');
      }
      return false;
    }
  }

  /// Gửi push notification đến nhiều users
  Future<bool> sendNotificationToUsers({
    required List<String> userIds,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      if (kDebugMode) {
        print('=== SENDING PUSH NOTIFICATIONS ===');
        print('To Users: $userIds');
        print('Title: $title');
        print('Body: $body');
        print('Data: $data');
        print('==================================');
      }
      
      final response = await _httpClient.post(
        Uri.parse('$_baseUrl/api/notifications/send-multiple'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'userIds': userIds,
          'title': title,
          'body': body,
          'data': data ?? {},
        }),
      );
      
      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (kDebugMode) {
          print('Push notifications sent successfully: ${result['successCount']}/${userIds.length}');
        }
        return true;
      } else {
        if (kDebugMode) {
          print('Failed to send push notifications: ${response.statusCode} - ${response.body}');
        }
        return false;
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error sending push notifications: $e');
      }
      return false;
    }
  }

  /// Gửi notification về đơn hàng
  Future<bool> sendOrderNotification({
    required String userId,
    required String orderId,
    required String status,
    double? totalAmount,
    int? itemCount,
  }) async {
    try {
      if (kDebugMode) {
        print('=== SENDING ORDER NOTIFICATION ===');
        print('To User: $userId');
        print('Order ID: $orderId');
        print('Status: $status');
        print('==================================');
      }
      
      // Thêm timeout để tránh treo app
      final response = await _httpClient.post(
        Uri.parse('$_baseUrl/api/notifications/order'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'userId': userId,
          'orderId': orderId,
          'status': status,
          'totalAmount': totalAmount,
          'itemCount': itemCount,
        }),
      ).timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          if (kDebugMode) {
            print('Timeout sending order notification - server may not be running');
          }
          throw TimeoutException('Server timeout', const Duration(seconds: 5));
        },
      );
      
      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (kDebugMode) {
          print('Order notification sent successfully: ${result['messageId']}');
        }
        return true;
      } else {
        if (kDebugMode) {
          print('Failed to send order notification: ${response.statusCode} - ${response.body}');
        }
        return false;
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error sending order notification: $e');
      }
      // Không throw error để app không bị crash
      return false;
    }
  }

  /// Gửi thông báo chi tiết về sản phẩm đã mua
  Future<bool> sendProductPurchaseNotification({
    required String userId,
    required String orderId,
    required List<Map<String, dynamic>> items,
    required double totalAmount,
  }) async {
    try {
      if (kDebugMode) {
        print('=== SENDING PRODUCT PURCHASE NOTIFICATION ===');
        print('To User: $userId');
        print('Order ID: $orderId');
        print('Items Count: ${items.length}');
        print('Total Amount: $totalAmount');
        print('=============================================');
      }
      
      // Thêm timeout để tránh treo app
      final response = await _httpClient.post(
        Uri.parse('$_baseUrl/api/notifications/product-purchase'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'userId': userId,
          'orderId': orderId,
          'items': items,
          'totalAmount': totalAmount,
        }),
      ).timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          if (kDebugMode) {
            print('Timeout sending product purchase notification - server may not be running');
          }
          throw TimeoutException('Server timeout', const Duration(seconds: 5));
        },
      );
      
      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (kDebugMode) {
          print('Product purchase notification sent successfully: ${result['messageId']}');
        }
        return true;
      } else {
        if (kDebugMode) {
          print('Failed to send product purchase notification: ${response.statusCode} - ${response.body}');
        }
        return false;
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error sending product purchase notification: $e');
      }
      // Không throw error để app không bị crash
      return false;
    }
  }

  /// Lưu FCM token của user
  Future<bool> saveFCMToken({
    required String userId,
    required String fcmToken,
  }) async {
    try {
      if (kDebugMode) {
        print('=== SAVING FCM TOKEN ===');
        print('User ID: $userId');
        print('FCM Token: $fcmToken');
        print('========================');
      }
      
      // Thêm timeout để tránh treo app
      final response = await _httpClient.post(
        Uri.parse('$_baseUrl/api/fcm/token'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'userId': userId,
          'fcmToken': fcmToken,
        }),
      ).timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          if (kDebugMode) {
            print('Timeout saving FCM token - server may not be running');
          }
          throw TimeoutException('Server timeout', const Duration(seconds: 5));
        },
      );
      
      if (response.statusCode == 200) {
        if (kDebugMode) {
          print('FCM token saved successfully');
        }
        return true;
      } else {
        if (kDebugMode) {
          print('Failed to save FCM token: ${response.statusCode} - ${response.body}');
        }
        return false;
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error saving FCM token: $e');
      }
      // Không throw error để app không bị crash
      return false;
    }
  }

  /// Gửi notification khuyến mãi
  Future<bool> sendPromotionNotification({
    required List<String> userIds,
    required String promotionTitle,
    required String promotionDescription,
    required String promotionId,
    String? imageUrl,
  }) async {
    return await sendNotificationToUsers(
      userIds: userIds,
      title: '🎉 Khuyến mãi mới: $promotionTitle',
      body: promotionDescription,
      data: {
        'promotionId': promotionId,
        'type': 'promotion',
        'imageUrl': imageUrl,
      },
    );
  }

  /// Gửi notification chat
  Future<bool> sendChatNotification({
    required String userId,
    required String senderName,
    required String message,
    required String chatId,
  }) async {
    return await sendNotificationToUser(
      userId: userId,
      title: '💬 Tin nhắn mới từ $senderName',
      body: message,
      data: {
        'chatId': chatId,
        'senderName': senderName,
        'type': 'chat',
      },
    );
  }

  /// Gửi notification hệ thống
  Future<bool> sendSystemNotification({
    required List<String> userIds,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    return await sendNotificationToUsers(
      userIds: userIds,
      title: title,
      body: body,
      data: data,
    );
  }

  /// Test gửi notification
  Future<bool> sendTestNotification({
    required String userId,
    String? customTitle,
    String? customBody,
  }) async {
    return await sendNotificationToUser(
      userId: userId,
      title: customTitle ?? '🧪 Test Notification',
      body: customBody ?? 'Đây là notification test được gửi vào ${DateTime.now().toString()}',
      data: {
        'type': 'test',
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }

  /// Lấy FCM token hiện tại
  String? getCurrentFCMToken() {
    try {
      // Lấy từ NotificationService
      final notificationService = Get.find<NotificationService>();
      final token = notificationService.fcmToken;
      if (kDebugMode) {
        print('Current FCM Token: $token');
      }
      return token.isNotEmpty ? token : null;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting FCM token: $e');
      }
      return null;
    }
  }

  /// In FCM token ra console để copy
  void printFCMToken() {
    final token = getCurrentFCMToken();
    if (token != null) {
      print('=== FCM TOKEN FOR COPY ===');
      print(token);
      print('==========================');
    } else {
      print('FCM token not available yet. Please wait for app to initialize.');
    }
  }
} 