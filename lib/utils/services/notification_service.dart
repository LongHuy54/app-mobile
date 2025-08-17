import 'dart:convert';
import 'dart:io';
import 'package:app_t_shop/data/repositories/authentication/authentication_repository.dart';
import 'package:app_t_shop/data/repositories/notification/notification_repository.dart';
import 'package:app_t_shop/features/shop/models/notification_model.dart';
import 'package:app_t_shop/utils/services/firebase_messaging_handler.dart';
import 'package:app_t_shop/utils/services/push_notification_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

class NotificationService extends GetxService {
  static NotificationService get instance => Get.find();
  
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  final NotificationRepository _notificationRepository = NotificationRepository.instance;
  
  final RxString _fcmToken = ''.obs;
  final RxInt _unreadCount = 0.obs;
  
  String get fcmToken => _fcmToken.value;
  int get unreadCount => _unreadCount.value;

  @override
  void onInit() {
    super.onInit();
    _initializeNotifications();
  }

  /// Khởi tạo notification service
  Future<void> _initializeNotifications() async {
    try {
      // Thiết lập background message handler
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      
      // Yêu cầu quyền notification
      await _requestPermissions();
      
      // Khởi tạo local notifications
      await _initializeLocalNotifications();
      
      // Lấy FCM token
      await _getFCMToken();
      
      // Thiết lập handlers cho push notifications
      _setupFirebaseMessaging();
      
    } catch (e) {
      if (kDebugMode) {
        print('Error initializing notifications: $e');
      }
    }
  }

  /// Yêu cầu quyền notification
  Future<void> _requestPermissions() async {
    if (Platform.isIOS) {
      final settings = await _firebaseMessaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );
      
      if (kDebugMode) {
        print('User granted permission: ${settings.authorizationStatus}');
      }
    } else if (Platform.isAndroid) {
      final status = await Permission.notification.request();
      if (kDebugMode) {
        print('Notification permission status: $status');
      }
    }
  }

  /// Khởi tạo local notifications
  Future<void> _initializeLocalNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    
    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    
    const InitializationSettings initializationSettings =
        InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );
    
    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );
  }

  /// Lấy FCM token
  Future<void> _getFCMToken() async {
    try {
      final token = await _firebaseMessaging.getToken();
      if (token != null) {
        _fcmToken.value = token;
        if (kDebugMode) {
          print('FCM Token: $token');
        }
        
        // Lưu FCM token lên server (nếu có user đăng nhập)
        await _saveFCMTokenToServer(token);
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error getting FCM token: $e');
      }
    }
  }

  /// Lưu FCM token lên server
  Future<void> _saveFCMTokenToServer(String token) async {
    try {
      // Import PushNotificationService
      final pushNotificationService = Get.find<PushNotificationService>();
      
      // Lấy user ID từ authentication (nếu có)
      // Trong thực tế, bạn sẽ lấy từ AuthenticationRepository
      final userId = 'RckIL3EvK6gLbtLsmltATuqxBoU2'; // User ID thực từ app
      
      if (userId.isNotEmpty) {
        await pushNotificationService.saveFCMToken(
          userId: userId,
          fcmToken: token,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error saving FCM token to server: $e');
      }
    }
  }

  /// Thiết lập Firebase Messaging
  void _setupFirebaseMessaging() {
    // Xử lý notification khi app đang mở
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    
    // Xử lý notification khi app được mở từ notification
    FirebaseMessaging.onMessageOpenedApp.listen(_handleBackgroundMessage);
    
    // Xử lý notification khi app được mở từ terminated state
    FirebaseMessaging.instance.getInitialMessage().then(_handleBackgroundMessage);
  }

  /// Xử lý notification khi app đang mở
  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    if (kDebugMode) {
      print('Got a message whilst in the foreground!');
      print('Message data: ${message.data}');
      print('Message notification: ${message.notification?.title}');
    }

    // Hiển thị local notification
    await _showLocalNotification(message);
    
    // Lưu notification vào database
    await _saveNotificationToDatabase(message);
    
    // Cập nhật unread count
    await _updateUnreadCount();
  }

  /// Xử lý notification khi app được mở từ background
  void _handleBackgroundMessage(RemoteMessage? message) {
    if (message != null) {
      if (kDebugMode) {
        print('App opened from notification: ${message.data}');
      }
      
      // Xử lý navigation dựa trên data
      _handleNotificationNavigation(message.data);
    }
  }

  /// Hiển thị local notification
  Future<void> _showLocalNotification(RemoteMessage message) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'default_channel',
      'Default Channel',
      channelDescription: 'Default notification channel',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
    );
    
    const DarwinNotificationDetails iOSPlatformChannelSpecifics =
        DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    
    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
      iOS: iOSPlatformChannelSpecifics,
    );
    
    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      message.notification?.title ?? 'Thông báo mới',
      message.notification?.body ?? '',
      platformChannelSpecifics,
      payload: json.encode(message.data),
    );
  }

  /// Lưu notification vào database
  Future<void> _saveNotificationToDatabase(RemoteMessage message) async {
    try {
      final userId = message.data['userId'];
      final currentUserId = AuthenticationRepository.instance.authUser?.uid;
      
      if (userId == null || userId.isEmpty) {
        if (kDebugMode) {
          print('Error: userId is null or empty in notification data');
        }
        return;
      }

      // Chỉ lưu thông báo nếu nó dành cho user hiện tại
      if (currentUserId != null && userId == currentUserId) {
        if (kDebugMode) {
          print('Saving notification to database for user: $userId');
        }
        
        await _notificationRepository.createNotification(
          userId: userId,
          title: message.notification?.title ?? 'Thông báo mới',
          body: message.notification?.body ?? '',
          type: _getNotificationTypeFromData(message.data),
          data: message.data,
          imageUrl: message.notification?.android?.imageUrl,
        );
        
        if (kDebugMode) {
          print('Notification saved successfully for user: $userId');
        }
      } else {
        if (kDebugMode) {
          print('Ignoring notification for user: $userId (current user: $currentUserId)');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error saving notification to database: $e');
      }
    }
  }

  /// Xác định loại notification từ data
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

  /// Xử lý navigation khi tap vào notification
  void _handleNotificationNavigation(Map<String, dynamic> data) {
    final type = data['type'];
    
    switch (type) {
      case 'order':
        // Navigate to order details
        final orderId = data['orderId'];
        if (orderId != null) {
          print('Navigating to order details from notification with orderId: $orderId');
          Get.toNamed('/order-details', arguments: orderId);
        } else {
          Get.toNamed('/notifications');
        }
        break;
      case 'product':
        // Navigate to product details
        final productId = data['productId'];
        if (productId != null) {
          Get.toNamed('/product-detail', arguments: productId);
        } else {
          Get.toNamed('/notifications');
        }
        break;
      case 'chat':
        // Navigate to chat
        final chatId = data['chatId'];
        if (chatId != null) {
          Get.toNamed('/chat', arguments: chatId);
        } else {
          Get.toNamed('/notifications');
        }
        break;
      default:
        // Navigate to notifications screen
        Get.toNamed('/notifications');
        break;
    }
  }

  /// Xử lý khi tap vào local notification
  void _onNotificationTapped(NotificationResponse response) {
    if (response.payload != null) {
      final data = json.decode(response.payload!);
      _handleNotificationNavigation(data);
    }
  }

  /// Cập nhật số lượng notifications chưa đọc
  Future<void> _updateUnreadCount() async {
    try {
      // Lấy userId từ authentication
      // final userId = AuthenticationRepository.instance.authUser?.uid;
      // if (userId != null) {
      //   final count = await _notificationRepository.getUnreadCount(userId);
      //   _unreadCount.value = count;
      // }
    } catch (e) {
      if (kDebugMode) {
        print('Error updating unread count: $e');
      }
    }
  }

  /// Gửi notification test
  Future<void> sendTestNotification() async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'test_channel',
      'Test Channel',
      channelDescription: 'Test notification channel',
      importance: Importance.max,
      priority: Priority.high,
    );
    
    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );
    
    await _localNotifications.show(
      0,
      'Test Notification',
      'This is a test notification',
      platformChannelSpecifics,
    );
  }

  /// Đăng ký topic để nhận notifications
  Future<void> subscribeToTopic(String topic) async {
    await _firebaseMessaging.subscribeToTopic(topic);
  }

  /// Hủy đăng ký topic
  Future<void> unsubscribeFromTopic(String topic) async {
    await _firebaseMessaging.unsubscribeFromTopic(topic);
  }
} 