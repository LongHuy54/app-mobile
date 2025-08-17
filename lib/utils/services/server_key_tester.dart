import 'dart:convert';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Helper class để test Server Key và gửi notification thử nghiệm
class ServerKeyTester {
  
  /// Test Server Key có hoạt động không
  static Future<bool> testServerKey(String serverKey) async {
    try {
      if (kDebugMode) {
        print('=== TESTING SERVER KEY ===');
        print('Server Key: ${serverKey.substring(0, 20)}...');
      }
      
      // Lấy FCM token hiện tại
      final fcmToken = await FirebaseMessaging.instance.getToken();
      if (fcmToken == null) {
        if (kDebugMode) {
          print('❌ No FCM token available');
        }
        return false;
      }
      
      if (kDebugMode) {
        print('FCM Token: ${fcmToken.substring(0, 20)}...');
      }
      
      // Gửi test notification
      final response = await http.post(
        Uri.parse('https://fcm.googleapis.com/fcm/send'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'key=$serverKey',
        },
        body: json.encode({
          'to': fcmToken,
          'notification': {
            'title': '🧪 Test Server Key',
            'body': 'Server Key hoạt động tốt! Thời gian: ${DateTime.now().toString()}',
          },
          'data': {
            'type': 'test',
            'timestamp': DateTime.now().millisecondsSinceEpoch.toString(),
            'message': 'Server Key test successful',
          },
          'priority': 'high',
          'android': {
            'notification': {
              'sound': 'default',
              'channelId': 'default',
              'priority': 'high',
            },
          },
        }),
      ).timeout(const Duration(seconds: 10));
      
      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (kDebugMode) {
          print('✅ Server Key test successful!');
          print('Message ID: ${result['message_id']}');
          print('Success: ${result['success']}');
        }
        return true;
      } else {
        if (kDebugMode) {
          print('❌ Server Key test failed!');
          print('Status Code: ${response.statusCode}');
          print('Response: ${response.body}');
        }
        return false;
      }
      
    } catch (e) {
      if (kDebugMode) {
        print('❌ Server Key test error: $e');
      }
      return false;
    }
  }
  
  /// Gửi notification test với Server Key
  static Future<bool> sendTestNotification({
    required String serverKey,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      final fcmToken = await FirebaseMessaging.instance.getToken();
      if (fcmToken == null) {
        if (kDebugMode) {
          print('❌ No FCM token available');
        }
        return false;
      }
      
      final response = await http.post(
        Uri.parse('https://fcm.googleapis.com/fcm/send'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'key=$serverKey',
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
          print('✅ Test notification sent successfully!');
          print('Message ID: ${result['message_id']}');
        }
        return true;
      } else {
        if (kDebugMode) {
          print('❌ Test notification failed!');
          print('Status Code: ${response.statusCode}');
          print('Response: ${response.body}');
        }
        return false;
      }
      
    } catch (e) {
      if (kDebugMode) {
        print('❌ Test notification error: $e');
      }
      return false;
    }
  }
  
  /// Kiểm tra FCM token có hợp lệ không
  static Future<bool> validateFCMToken() async {
    try {
      final fcmToken = await FirebaseMessaging.instance.getToken();
      if (fcmToken == null) {
        if (kDebugMode) {
          print('❌ FCM token is null');
        }
        return false;
      }
      
      if (kDebugMode) {
        print('✅ FCM token is valid');
        print('Token: ${fcmToken.substring(0, 20)}...');
      }
      return true;
      
    } catch (e) {
      if (kDebugMode) {
        print('❌ FCM token validation error: $e');
      }
      return false;
    }
  }
  
  /// Lấy thông tin FCM token
  static Future<Map<String, dynamic>> getFCMTokenInfo() async {
    try {
      final fcmToken = await FirebaseMessaging.instance.getToken();
      final isTokenValid = fcmToken != null;
      
      return {
        'token': fcmToken,
        'isValid': isTokenValid,
        'tokenLength': fcmToken?.length ?? 0,
        'timestamp': DateTime.now().toIso8601String(),
      };
      
    } catch (e) {
      return {
        'token': null,
        'isValid': false,
        'error': e.toString(),
        'timestamp': DateTime.now().toIso8601String(),
      };
    }
  }
  
  /// Test toàn bộ hệ thống notification
  static Future<Map<String, dynamic>> testFullNotificationSystem(String serverKey) async {
    final results = <String, dynamic>{};
    
    // Test 1: Validate FCM token
    results['fcmTokenValid'] = await validateFCMToken();
    
    // Test 2: Test Server Key
    results['serverKeyValid'] = await testServerKey(serverKey);
    
    // Test 3: Get FCM token info
    results['fcmTokenInfo'] = await getFCMTokenInfo();
    
    // Test 4: Send test notification
    results['testNotificationSent'] = await sendTestNotification(
      serverKey: serverKey,
      title: '🧪 Full System Test',
      body: 'Hệ thống notification hoạt động hoàn hảo!',
      data: {
        'type': 'system_test',
        'timestamp': DateTime.now().millisecondsSinceEpoch.toString(),
      },
    );
    
    results['timestamp'] = DateTime.now().toIso8601String();
    results['overallStatus'] = results['fcmTokenValid'] && 
                               results['serverKeyValid'] && 
                               results['testNotificationSent'];
    
    if (kDebugMode) {
      print('=== FULL SYSTEM TEST RESULTS ===');
      print('FCM Token Valid: ${results['fcmTokenValid']}');
      print('Server Key Valid: ${results['serverKeyValid']}');
      print('Test Notification Sent: ${results['testNotificationSent']}');
      print('Overall Status: ${results['overallStatus']}');
      print('================================');
    }
    
    return results;
  }
}

/// Cách sử dụng:
/// 
/// ```dart
/// // Test Server Key
/// final isValid = await ServerKeyTester.testServerKey('YOUR_SERVER_KEY');
/// 
/// // Test toàn bộ hệ thống
/// final results = await ServerKeyTester.testFullNotificationSystem('YOUR_SERVER_KEY');
/// 
/// // Gửi notification test
/// final sent = await ServerKeyTester.sendTestNotification(
///   serverKey: 'YOUR_SERVER_KEY',
///   title: 'Test Title',
///   body: 'Test Body',
///   data: {'key': 'value'},
/// );
/// ``` 