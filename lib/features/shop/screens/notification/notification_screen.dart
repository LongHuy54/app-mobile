import 'package:app_t_shop/common/widgets/appbar/appbar.dart';
import 'package:app_t_shop/features/shop/controllers/notification_controller.dart';
import 'package:app_t_shop/features/shop/models/notification_model.dart';
import 'package:app_t_shop/features/shop/screens/notification/widgets/notification_tile.dart';
import 'package:app_t_shop/routers/routers.dart';
import 'package:app_t_shop/utils/constants/colors.dart';
import 'package:app_t_shop/utils/constants/image_strings.dart';
import 'package:app_t_shop/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(NotificationController());
    final darkMode = THelperFunctions.isDarkMode(context);

    return Scaffold(
      appBar: TAppBar(
        title: Text(
          'Thông báo',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        showBackArrow: true,
        actions: [
          Obx(() {
            if (controller.notifications.isNotEmpty) {
              return PopupMenuButton<String>(
                onSelected: (value) {
                  switch (value) {
                    case 'mark_all_read':
                      controller.markAllAsRead();
                      break;
                    case 'delete_all':
                      _showDeleteAllDialog(context, controller);
                      break;
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'mark_all_read',
                    child: Row(
                      children: [
                        Icon(Iconsax.tick_circle),
                        SizedBox(width: 8),
                        Text('Đánh dấu tất cả đã đọc'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete_all',
                    child: Row(
                      children: [
                        Icon(Iconsax.trash),
                        SizedBox(width: 8),
                        Text('Xóa tất cả'),
                      ],
                    ),
                  ),
                ],
                child: const Icon(Iconsax.more),
              );
            }
            return const SizedBox.shrink();
          }),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (controller.notifications.isEmpty) {
          return _buildEmptyState(context, darkMode);
        }

        return RefreshIndicator(
          onRefresh: controller.refreshNotifications,
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: controller.notifications.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final notification = controller.notifications[index];
              return NotificationTile(
                notification: notification,
                onTap: () => _handleNotificationTap(notification, controller),
                onDelete: () => controller.deleteNotification(notification.id),
              );
            },
          ),
        );
      }),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool darkMode) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            size: 200,
            color: darkMode ? TColors.grey : TColors.darkGrey,
            Iconsax.notification,
          ),
          const SizedBox(height: 16),
          Text(
            'Chưa có thông báo nào',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Khi có thông báo mới, chúng sẽ xuất hiện ở đây',
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  void _handleNotificationTap(NotificationModel notification, NotificationController controller) {
    // Đánh dấu đã đọc
    if (!notification.isRead) {
      controller.markAsRead(notification.id);
    }

    // Xử lý navigation dựa trên loại notification
    switch (notification.type) {
      case NotificationType.order:
        // Navigate to order details
        if (notification.data?['orderId'] != null) {
          final orderId = notification.data!['orderId'];
          print('Navigating to order details with orderId: $orderId');
          Get.toNamed(TRoutes.orderDetails, arguments: orderId);
        }
        break;
      case NotificationType.promotion:
        // Navigate to promotion details
        if (notification.data?['promotionId'] != null) {
          Get.toNamed('/promotion-details', arguments: notification.data!['promotionId']);
        }
        break;
      case NotificationType.chat:
        // Navigate to chat
        if (notification.data?['chatId'] != null) {
          Get.toNamed('/chat', arguments: notification.data!['chatId']);
        }
        break;
      case NotificationType.review:
        // Navigate to review details
        if (notification.data?['reviewId'] != null) {
          Get.toNamed('/review-details', arguments: notification.data!['reviewId']);
        }
        break;
      case NotificationType.system:
      default:
        // Stay on notification screen
        break;
    }
  }

  void _showDeleteAllDialog(BuildContext context, NotificationController controller) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa tất cả thông báo'),
        content: const Text('Bạn có chắc chắn muốn xóa tất cả thông báo? Hành động này không thể hoàn tác.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              controller.deleteAllNotifications();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }


} 