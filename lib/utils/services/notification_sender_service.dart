import 'dart:convert';
import 'package:app_t_shop/data/repositories/notification/notification_repository.dart';
import 'package:app_t_shop/features/shop/models/notification_model.dart';
import 'package:app_t_shop/utils/constants/api_constants.dart';
import 'package:app_t_shop/utils/popups/loaders.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

class NotificationSenderService extends GetxService {
  static NotificationSenderService get instance => Get.find();
  
  final NotificationRepository _notificationRepository = NotificationRepository.instance;

  /// Gửi notification đến một user cụ thể
  Future<bool> sendNotificationToUser({
    required String userId,
    required String title,
    required String body,
    required NotificationType type,
    Map<String, dynamic>? data,
    String? imageUrl,
  }) async {
    try {
      // Lưu notification vào database
      await _notificationRepository.createNotification(
        userId: userId,
        title: title,
        body: body,
        type: type,
        data: data,
        imageUrl: imageUrl,
      );

      // Gửi push notification qua FCM (nếu có server)
      await _sendPushNotification(
        userId: userId,
        title: title,
        body: body,
        data: data,
      );

      return true;
    } catch (e) {
      TLoaders.errorSnackBar(title: 'Lỗi', message: 'Không thể gửi notification: $e');
      return false;
    }
  }

  /// Gửi notification đến nhiều users
  Future<bool> sendNotificationToUsers({
    required List<String> userIds,
    required String title,
    required String body,
    required NotificationType type,
    Map<String, dynamic>? data,
    String? imageUrl,
  }) async {
    try {
      // Lưu notifications vào database
      for (String userId in userIds) {
        await _notificationRepository.createNotification(
          userId: userId,
          title: title,
          body: body,
          type: type,
          data: data,
          imageUrl: imageUrl,
        );
      }

      // Gửi push notifications qua FCM (nếu có server)
      await _sendPushNotificationToMultipleUsers(
        userIds: userIds,
        title: title,
        body: body,
        data: data,
      );

      return true;
    } catch (e) {
      TLoaders.errorSnackBar(title: 'Lỗi', message: 'Không thể gửi notifications: $e');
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
      type: NotificationType.promotion,
      data: {
        'promotionId': promotionId,
        'type': 'promotion',
      },
      imageUrl: imageUrl,
    );
  }

  /// Gửi notification về đơn hàng
  Future<bool> sendOrderNotification({
    required String userId,
    required String orderId,
    required String status,
    String? customMessage,
  }) async {
    String title = '';
    String body = '';

    switch (status) {
      case 'processing':
        title = '🔄 Đơn hàng đang được xử lý';
        body = customMessage ?? 'Đơn hàng #$orderId của bạn đang được chuẩn bị.';
        break;
      case 'shipped':
        title = '📦 Đơn hàng đã được giao';
        body = customMessage ?? 'Đơn hàng #$orderId đã được giao và đang trên đường đến bạn.';
        break;
      case 'delivered':
        title = '✅ Đơn hàng đã được giao thành công';
        body = customMessage ?? 'Đơn hàng #$orderId đã được giao thành công. Cảm ơn bạn!';
        break;
      case 'cancelled':
        title = '❌ Đơn hàng đã bị hủy';
        body = customMessage ?? 'Đơn hàng #$orderId của bạn đã bị hủy.';
        break;
      default:
        title = '📋 Cập nhật đơn hàng';
        body = customMessage ?? 'Đơn hàng #$orderId có cập nhật mới.';
    }

    return await sendNotificationToUser(
      userId: userId,
      title: title,
      body: body,
      type: NotificationType.order,
      data: {
        'orderId': orderId,
        'status': status,
        'type': 'order',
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
      type: NotificationType.chat,
      data: {
        'chatId': chatId,
        'senderName': senderName,
        'type': 'chat',
      },
    );
  }

  /// Gửi notification review
  Future<bool> sendReviewNotification({
    required String userId,
    required String productName,
    required String reviewId,
  }) async {
    return await sendNotificationToUser(
      userId: userId,
      title: '⭐ Đánh giá mới cho $productName',
      body: 'Có đánh giá mới cho sản phẩm $productName. Hãy xem ngay!',
      type: NotificationType.review,
      data: {
        'reviewId': reviewId,
        'productName': productName,
        'type': 'review',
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
      type: NotificationType.system,
      data: data,
    );
  }

  /// Gửi push notification qua FCM (cần server)
  Future<void> _sendPushNotification({
    required String userId,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      // Hiện tại chỉ log để debug, không gửi HTTP request
      print('=== PUSH NOTIFICATION WOULD BE SENT ===');
      print('To User: $userId');
      print('Title: $title');
      print('Body: $body');
      print('Data: $data');
      print('=====================================');
      
      // Gửi request đến server để gửi push notification
      // final response = await _httpClient.post(
      //   '${TApiConstants.baseUrl}/notifications/send',
      //   body: json.encode({
      //     'userId': userId,
      //     'title': title,
      //     'body': body,
      //     'data': data,
      //   }),
      //   headers: {
      //     'Content-Type': 'application/json',
      //     // Thêm authorization header nếu cần
      //   },
      // );

      // if (response.statusCode != 200) {
      //   throw 'Failed to send push notification: ${response.statusCode}';
      // }
    } catch (e) {
      // Log error nhưng không throw để không ảnh hưởng đến việc lưu notification
      print('Error sending push notification: $e');
    }
  }

  /// Gửi push notification đến nhiều users
  Future<void> _sendPushNotificationToMultipleUsers({
    required List<String> userIds,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      // Hiện tại chỉ log để debug, không gửi HTTP request
      print('=== PUSH NOTIFICATIONS WOULD BE SENT ===');
      print('To Users: $userIds');
      print('Title: $title');
      print('Body: $body');
      print('Data: $data');
      print('=======================================');
      
      // final response = await _httpClient.post(
      //   '${TApiConstants.baseUrl}/notifications/send-multiple',
      //   body: json.encode({
      //     'userIds': userIds,
      //     'title': title,
      //     'body': body,
      //     'data': data,
      //   }),
      //   headers: {
      //     'Content-Type': 'application/json',
      //   },
      // );

      // if (response.statusCode != 200) {
      //   throw 'Failed to send push notifications: ${response.statusCode}';
      // }
    } catch (e) {
      print('Error sending push notifications: $e');
    }
  }

  /// Lấy danh sách FCM tokens của users (cần server)
  Future<List<String>> getUserFCMTokens(List<String> userIds) async {
    try {
      // Hiện tại chỉ log để debug, không gửi HTTP request
      print('=== GET FCM TOKENS WOULD BE CALLED ===');
      print('User IDs: $userIds');
      print('=====================================');
      
      // final response = await _httpClient.post(
      //   '${TApiConstants.baseUrl}/notifications/tokens',
      //   body: json.encode({'userIds': userIds}),
      //   headers: {
      //     'Content-Type': 'application/json',
      //   },
      // );

      // if (response.statusCode == 200) {
      //   final data = json.decode(response.body);
      //   return List<String>.from(data['tokens'] ?? []);
      // }
      return [];
    } catch (e) {
      print('Error getting FCM tokens: $e');
      return [];
    }
  }
} 