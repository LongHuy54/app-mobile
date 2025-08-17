import 'package:app_t_shop/features/shop/models/notification_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class NotificationRepository {
  static NotificationRepository get instance => NotificationRepository();
  final _db = FirebaseFirestore.instance;

  /// Lưu notification vào Firestore
  Future<void> saveNotification(NotificationModel notification) async {
    try {
      // Đảm bảo userId không rỗng
      if (notification.userId.isEmpty) {
        throw 'userId không được để trống khi lưu notification';
      }

      print('Saving notification to Firestore: ${notification.id} for user: ${notification.userId}');

      await _db
          .collection('notifications')
          .doc(notification.id)
          .set(notification.toJson());

      print('Notification saved successfully to Firestore');
    } catch (e) {
      print('Error saving notification to Firestore: $e');
      throw 'Không thể lưu notification: $e';
    }
  }

  /// Lấy tất cả notifications của user
  Future<List<NotificationModel>> fetchUserNotifications(String userId) async {
    try {
      // Đảm bảo userId không rỗng
      if (userId.isEmpty) {
        print('Error: userId is empty when fetching notifications');
        return [];
      }

      print('Fetching notifications for user: $userId');

      final snapshot = await _db
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      final notifications = snapshot.docs
          .map((doc) => NotificationModel.fromJson(doc.data()))
          .toList();

      print('Found ${notifications.length} notifications for user: $userId');
      
      return notifications;
    } catch (e) {
      print('Error fetching notifications for user $userId: $e');
      throw 'Không thể lấy notifications: $e';
    }
  }

  /// Đánh dấu notification đã đọc
  Future<void> markAsRead(String notificationId) async {
    try {
      await _db
          .collection('notifications')
          .doc(notificationId)
          .update({'isRead': true});
    } catch (e) {
      throw 'Không thể cập nhật trạng thái notification: $e';
    }
  }

  /// Đánh dấu tất cả notifications đã đọc
  Future<void> markAllAsRead(String userId) async {
    try {
      final batch = _db.batch();
      final snapshot = await _db
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      for (var doc in snapshot.docs) {
        batch.update(doc.reference, {'isRead': true});
      }

      await batch.commit();
    } catch (e) {
      throw 'Không thể cập nhật trạng thái notifications: $e';
    }
  }

  /// Xóa notification
  Future<void> deleteNotification(String notificationId) async {
    try {
      await _db.collection('notifications').doc(notificationId).delete();
    } catch (e) {
      throw 'Không thể xóa notification: $e';
    }
  }

  /// Xóa tất cả notifications của user
  Future<void> deleteAllNotifications(String userId) async {
    try {
      final batch = _db.batch();
      final snapshot = await _db
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .get();

      for (var doc in snapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
    } catch (e) {
      throw 'Không thể xóa notifications: $e';
    }
  }

  /// Lấy số lượng notifications chưa đọc
  Future<int> getUnreadCount(String userId) async {
    try {
      final snapshot = await _db
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      return snapshot.docs.length;
    } catch (e) {
      throw 'Không thể lấy số lượng notifications chưa đọc: $e';
    }
  }

  /// Tạo notification mới
  Future<NotificationModel> createNotification({
    required String userId,
    required String title,
    required String body,
    required NotificationType type,
    Map<String, dynamic>? data,
    String? imageUrl,
  }) async {
    // Đảm bảo userId không rỗng
    if (userId.isEmpty) {
      throw 'userId không được để trống';
    }

    print('Creating notification for user: $userId with title: $title');

    final notification = NotificationModel(
      id: UniqueKey().toString(),
      userId: userId,
      title: title,
      body: body,
      type: type,
      data: data,
      createdAt: DateTime.now(),
      imageUrl: imageUrl,
    );

    await saveNotification(notification);
    print('Notification created successfully with ID: ${notification.id} for user: $userId');
    return notification;
  }
} 