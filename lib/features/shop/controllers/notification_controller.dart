import 'package:app_t_shop/data/repositories/authentication/authentication_repository.dart';
import 'package:app_t_shop/data/repositories/notification/notification_repository.dart';
import 'package:app_t_shop/features/shop/models/notification_model.dart';
import 'package:app_t_shop/utils/popups/loaders.dart';
import 'package:get/get.dart';

class NotificationController extends GetxController {
  static NotificationController get instance => Get.find();

  final _notificationRepository = NotificationRepository.instance;
  final _authRepository = AuthenticationRepository.instance;

  final RxList<NotificationModel> notifications = <NotificationModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxInt unreadCount = 0.obs;

  @override
  void onInit() {
    super.onInit();
    fetchNotifications();
  }

  /// Lấy tất cả notifications của user
  Future<void> fetchNotifications() async {
    try {
      isLoading.value = true;
      
      final userId = _authRepository.authUser?.uid;
      if (userId == null || userId.isEmpty) {
        print('No authenticated user found, clearing notifications');
        notifications.clear();
        unreadCount.value = 0;
        return;
      }

      print('Fetching notifications for authenticated user: $userId');

      final userNotifications = await _notificationRepository.fetchUserNotifications(userId);
      
      // Đảm bảo chỉ lấy thông báo của user hiện tại
      final filteredNotifications = userNotifications.where((notification) => 
        notification.userId == userId
      ).toList();

      notifications.assignAll(filteredNotifications);
      
      // Cập nhật số lượng chưa đọc
      unreadCount.value = notifications.where((notification) => !notification.isRead).length;
      
      print('Loaded ${notifications.length} notifications for user: $userId');
      
    } catch (e) {
      print('Error fetching notifications: $e');
      TLoaders.errorSnackBar(title: 'Lỗi', message: 'Không thể tải notifications: $e');
    } finally {
      isLoading.value = false;
    }
  }

  /// Đánh dấu notification đã đọc
  Future<void> markAsRead(String notificationId) async {
    try {
      await _notificationRepository.markAsRead(notificationId);
      
      // Cập nhật local state
      final index = notifications.indexWhere((notification) => notification.id == notificationId);
      if (index != -1) {
        notifications[index] = notifications[index].copyWith(isRead: true);
        unreadCount.value = notifications.where((notification) => !notification.isRead).length;
      }
    } catch (e) {
      TLoaders.errorSnackBar(title: 'Lỗi', message: 'Không thể cập nhật trạng thái: $e');
    }
  }

  /// Đánh dấu tất cả notifications đã đọc
  Future<void> markAllAsRead() async {
    try {
      final userId = _authRepository.authUser?.uid;
      if (userId == null) return;

      await _notificationRepository.markAllAsRead(userId);
      
      // Cập nhật local state
      for (int i = 0; i < notifications.length; i++) {
        notifications[i] = notifications[i].copyWith(isRead: true);
      }
      unreadCount.value = 0;
      
      TLoaders.successSnackBar(title: 'Thành công', message: 'Đã đánh dấu tất cả đã đọc');
    } catch (e) {
      TLoaders.errorSnackBar(title: 'Lỗi', message: 'Không thể cập nhật trạng thái: $e');
    }
  }

  /// Xóa notification
  Future<void> deleteNotification(String notificationId) async {
    try {
      await _notificationRepository.deleteNotification(notificationId);
      
      // Cập nhật local state
      notifications.removeWhere((notification) => notification.id == notificationId);
      unreadCount.value = notifications.where((notification) => !notification.isRead).length;
      
      TLoaders.successSnackBar(title: 'Thành công', message: 'Đã xóa notification');
    } catch (e) {
      TLoaders.errorSnackBar(title: 'Lỗi', message: 'Không thể xóa notification: $e');
    }
  }

  /// Xóa tất cả notifications
  Future<void> deleteAllNotifications() async {
    try {
      final userId = _authRepository.authUser?.uid;
      if (userId == null) return;

      await _notificationRepository.deleteAllNotifications(userId);
      
      // Cập nhật local state
      notifications.clear();
      unreadCount.value = 0;
      
      TLoaders.successSnackBar(title: 'Thành công', message: 'Đã xóa tất cả notifications');
    } catch (e) {
      TLoaders.errorSnackBar(title: 'Lỗi', message: 'Không thể xóa notifications: $e');
    }
  }



  /// Lọc notifications theo loại
  List<NotificationModel> getNotificationsByType(NotificationType type) {
    return notifications.where((notification) => notification.type == type).toList();
  }

  /// Lấy notifications chưa đọc
  List<NotificationModel> get unreadNotifications {
    return notifications.where((notification) => !notification.isRead).toList();
  }

  /// Lấy notifications đã đọc
  List<NotificationModel> get readNotifications {
    return notifications.where((notification) => notification.isRead).toList();
  }

  /// Kiểm tra có notifications chưa đọc không
  bool get hasUnreadNotifications => unreadCount.value > 0;

  /// Lấy notification mới nhất
  NotificationModel? get latestNotification {
    if (notifications.isEmpty) return null;
    return notifications.first;
  }

  /// Refresh notifications
  Future<void> refreshNotifications() async {
    await fetchNotifications();
  }
} 