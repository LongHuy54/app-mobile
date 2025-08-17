import 'package:app_t_shop/features/shop/controllers/notification_controller.dart';
import 'package:app_t_shop/utils/constants/colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

class NotificationBadge extends StatelessWidget {
  final VoidCallback? onTap;
  final double size;
  final Color? backgroundColor;
  final Color? textColor;

  const NotificationBadge({
    super.key,
    this.onTap,
    this.size = 24,
    this.backgroundColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final notificationController = Get.find<NotificationController>();
      final unreadCount = notificationController.unreadCount.value;

      return GestureDetector(
        onTap: onTap ?? () => Get.toNamed('/notifications'),
        child: Stack(
          children: [
            Icon(
              Iconsax.notification,
              size: size,
              color: Theme.of(context).iconTheme.color,
            ),
            if (unreadCount > 0)
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: backgroundColor ?? TColors.colorApp,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  constraints: BoxConstraints(
                    minWidth: size * 0.6,
                    minHeight: size * 0.6,
                  ),
                  child: Text(
                    unreadCount > 99 ? '99+' : unreadCount.toString(),
                    style: TextStyle(
                      color: textColor ?? TColors.white,
                      fontSize: size * 0.4,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }
} 