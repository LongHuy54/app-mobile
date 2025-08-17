import 'package:app_t_shop/features/shop/models/notification_model.dart';
import 'package:app_t_shop/utils/constants/colors.dart';
import 'package:app_t_shop/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';

class NotificationTile extends StatelessWidget {
  final NotificationModel notification;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const NotificationTile({
    super.key,
    required this.notification,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final darkMode = THelperFunctions.isDarkMode(context);
    
    return Dismissible(
      key: Key(notification.id),
      direction: DismissDirection.endToStart,
      onDismissed: (direction) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(
          Iconsax.trash,
          color: TColors.white,
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: darkMode ? TColors.darkGrey : TColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: notification.isRead 
                ? Colors.transparent 
                : TColors.colorApp.withOpacity(0.3),
            width: notification.isRead ? 0 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: darkMode 
                  ? Colors.black.withOpacity(0.1) 
                  : Colors.grey.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.all(16),
          leading: _buildLeadingIcon(darkMode),
          title: Text(
            notification.title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: notification.isRead ? FontWeight.normal : FontWeight.w600,
              color: notification.isRead 
                  ? (darkMode ? TColors.grey : TColors.darkGrey)
                  : (darkMode ? TColors.white : TColors.black),
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                notification.body,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: darkMode ? TColors.grey : TColors.darkGrey,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Text(
                _formatTime(notification.createdAt),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: darkMode ? TColors.grey : TColors.darkGrey,
                ),
              ),
            ],
          ),
          trailing: notification.isRead 
              ? null 
              : Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: TColors.colorApp,
                    shape: BoxShape.circle,
                  ),
                ),
          onTap: onTap,
        ),
      ),
    );
  }

  Widget _buildLeadingIcon(bool darkMode) {
    IconData iconData;
    Color iconColor;

    switch (notification.type) {
      case NotificationType.order:
        iconData = Iconsax.box;
        iconColor = TColors.colorApp;
        break;
      case NotificationType.promotion:
        iconData = Iconsax.discount_shape;
        iconColor = Colors.orange;
        break;
      case NotificationType.chat:
        iconData = Iconsax.message;
        iconColor = Colors.blue;
        break;
      case NotificationType.review:
        iconData = Iconsax.star;
        iconColor = Colors.amber;
        break;
      case NotificationType.system:
      default:
        iconData = Iconsax.notification;
        iconColor = darkMode ? TColors.grey : TColors.darkGrey;
        break;
    }

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: iconColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        iconData,
        color: iconColor,
        size: 20,
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return DateFormat('dd/MM/yyyy').format(dateTime);
    } else if (difference.inHours > 0) {
      return '${difference.inHours} giờ trước';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} phút trước';
    } else {
      return 'Vừa xong';
    }
  }
} 