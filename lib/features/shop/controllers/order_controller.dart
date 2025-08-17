import 'package:app_t_shop/common/widgets/success_screen/success_screen.dart';
import 'package:app_t_shop/data/repositories/authentication/authentication_repository.dart';
import 'package:app_t_shop/data/repositories/notification/notification_repository.dart';
import 'package:app_t_shop/data/repositories/order/order_repository.dart';
import 'package:app_t_shop/utils/services/push_notification_service.dart';
import 'package:app_t_shop/utils/services/firebase_notification_service.dart';
import 'package:app_t_shop/features/personalization/controllers/address/address_controller.dart';
import 'package:app_t_shop/features/shop/controllers/cart_controller.dart';
import 'package:app_t_shop/features/shop/controllers/product/checkout_controller.dart';
import 'package:app_t_shop/features/shop/models/notification_model.dart';
import 'package:app_t_shop/features/shop/screens/home/home.dart';
import 'package:app_t_shop/features/shop/screens/order/order.dart';
import 'package:app_t_shop/navigation_menu.dart';
import 'package:app_t_shop/utils/constants/enums.dart';
import 'package:app_t_shop/utils/constants/image_strings.dart';
import 'package:app_t_shop/utils/popups/full_screen_loader.dart';
import 'package:app_t_shop/utils/popups/loaders.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';

import '../models/cart_item_model.dart';
import '../models/order_model.dart';
import '../screens/order/success_order_screen.dart';

class OrderController extends GetxController{
  static OrderController get instance => Get.find();

  CartController get cartController => Get.find<CartController>();
  AddressController get addressController => Get.find<AddressController>();
  CheckoutController get checkoutController => Get.find<CheckoutController>();
  final orderRepository = Get.put(OrderRepository());
  final notificationRepository = NotificationRepository.instance;
  final pushNotificationService = PushNotificationService.instance;

  Future<List<OrderModel>> fetchUserOrders() async {
    try{
      final userOrders = await orderRepository.fetchUserOrders();
      return userOrders;
    }catch(e){
      TLoaders.warningSnackBar(title: 'Lỗi hiển thị đơn hàng người dùng!', message: e.toString());
      return [];
    }
  }

  /// Hủy đơn hàng
  Future<void> cancelOrder(String orderId) async {
    try {
      final userId = AuthenticationRepository.instance.authUser?.uid ?? '';
      if (userId.isEmpty) throw 'Không tìm thấy người dùng';

      TFullScreenLoader.openLoadingDialog('Đang hủy đơn hàng...', TImages.loading);

      await orderRepository.cancelOrder(orderId: orderId, userId: userId);

      // Gửi notification về việc hủy đơn hàng
      await notificationRepository.createNotification(
        userId: userId,
        title: 'Đơn hàng đã được hủy',
        body: 'Đơn hàng #$orderId của bạn đã được hủy thành công.',
        type: NotificationType.order,
        data: {
          'orderId': orderId,
          'action': 'cancelled',
        },
      );

      TFullScreenLoader.stopLoading();
      TLoaders.successSnackBar(title: 'Thành công', message: 'Đơn hàng đã được hủy.');

      // Optional: Gọi lại fetchUserOrders() nếu bạn có danh sách đơn hàng đang hiển thị.
    } catch (e) {
      TFullScreenLoader.stopLoading();
      TLoaders.errorSnackBar(title: 'Lỗi', message: e.toString());
    }
  }


  void processOrder({List<CartItemModel>? itemsToCheckout}) async {
    try {
      TFullScreenLoader.openLoadingDialog('Đang cập nhật đơn hàng của bạn', TImages.emptyAnimation);

      final userId = AuthenticationRepository.instance.authUser?.uid ?? '';
      if (userId.isEmpty) return;

      // Nếu không truyền gì thì lấy toàn bộ giỏ hàng
      final items = itemsToCheckout ?? cartController.cartItems.toList();

      // Tính tổng tiền
      final double totalAmount = items.fold(0.0, (sum, item) => sum + item.price * item.quantity);

      // Tạo doc ref mới để lấy ID chuẩn
      final order = OrderModel(
        id: UniqueKey().toString(),
        userId: userId,
        status: OrderStatus.pending,
        totalAmount: totalAmount + 50,
        orderDate: DateTime.now(),
        paymentMethod: checkoutController.selectedPaymentMethod.value.name,
        address: addressController.selectedAddress.value,
        deliveryDate: DateTime.now(),
        items: items,
      );

      await orderRepository.saveOrder(order, userId);

      // Gửi thông báo chi tiết về sản phẩm đã mua
      await sendProductPurchaseNotification(
        userId: userId,
        orderId: order.id,
        items: items,
        totalAmount: totalAmount + 50,
      );

      // Xoá từng sản phẩm đã thanh toán khỏi giỏ hàng
      for (var item in items) {
        cartController.cartItems.removeWhere((cartItem) =>
        cartItem.productId == item.productId &&
            cartItem.variationId == item.variationId);
      }

      cartController.updateCart();
      TFullScreenLoader.stopLoading();

      Get.off(() => SuccessOrderScreen(
        image: TImages.orderComplete,
        title: 'Thanh toán thành công',
        subTitle: 'Đơn hàng của bạn sẽ sớm được giao đến',
        onPressed: () => Get.offAll(() => const NavigationMenuScreen()),
      ));
    } catch (e) {
      TFullScreenLoader.stopLoading();
      Get.snackbar('Lỗi', 'Đã xảy ra lỗi khi xử lý đơn hàng');
    }
  }

  /// Gửi notification về đơn hàng
  Future<void> sendOrderNotification({
    required String userId,
    required String orderId,
    required String status,
    double? totalAmount,
    int? itemCount,
  }) async {
    try {
      // Đảm bảo userId không rỗng
      if (userId.isEmpty) {
        print('Error: userId is empty for order notification');
        return;
      }

      // Log để debug
      print('Sending order notification to user: $userId for order: $orderId');

      String title = '';
      String body = '';
      Map<String, dynamic> data = {
        'orderId': orderId,
        'type': 'order',
        'status': status,
        'userId': userId, // Thêm userId vào data để đảm bảo
      };

      switch (status) {
        case 'created':
          title = '🎉 Đặt hàng thành công!';
          body = 'Đơn hàng #$orderId của bạn đã được đặt thành công. Chúng tôi sẽ xử lý và giao hàng sớm nhất.';
          data['action'] = 'created';
          data['totalAmount'] = totalAmount;
          data['itemCount'] = itemCount;
          break;
        case 'processing':
          title = '🔄 Đơn hàng đang được xử lý';
          body = 'Đơn hàng #$orderId của bạn đang được chuẩn bị và sẽ sớm được giao.';
          data['action'] = 'processing';
          break;
        case 'shipped':
          title = '📦 Đơn hàng đã được giao';
          body = 'Đơn hàng #$orderId của bạn đã được giao và đang trên đường đến bạn.';
          data['action'] = 'shipped';
          break;
        case 'delivered':
          title = '✅ Đơn hàng đã được giao thành công';
          body = 'Đơn hàng #$orderId đã được giao thành công. Cảm ơn bạn đã mua hàng!';
          data['action'] = 'delivered';
          break;
        case 'cancelled':
          title = '❌ Đơn hàng đã bị hủy';
          body = 'Đơn hàng #$orderId của bạn đã bị hủy.';
          data['action'] = 'cancelled';
          break;
        default:
          title = '📋 Cập nhật đơn hàng';
          body = 'Đơn hàng #$orderId có cập nhật mới.';
          data['action'] = 'updated';
      }

      // Lưu notification vào database với userId chính xác
      final notification = await notificationRepository.createNotification(
        userId: userId,
        title: title,
        body: body,
        type: NotificationType.order,
        data: data,
      );

      print('Notification saved with ID: ${notification.id} for user: $userId');

      // Gửi push notification thực sự chỉ cho user này
      await pushNotificationService.sendOrderNotification(
        userId: userId,
        orderId: orderId,
        status: status,
        totalAmount: totalAmount,
        itemCount: itemCount,
      );

      print('Push notification sent successfully to user: $userId');

    } catch (e) {
      print('Error sending order notification: $e');
    }
  }

  /// Gửi thông báo chi tiết về sản phẩm đã mua
  Future<void> sendProductPurchaseNotification({
    required String userId,
    required String orderId,
    required List<CartItemModel> items,
    required double totalAmount,
  }) async {
    try {
      // Đảm bảo userId không rỗng
      if (userId.isEmpty) {
        print('Error: userId is empty for product purchase notification');
        return;
      }

      print('Sending product purchase notification to user: $userId for order: $orderId');

      // Tạo danh sách tên sản phẩm
      List<String> productNames = [];
      for (var item in items) {
        productNames.add(item.title);
      }

      // Tạo nội dung thông báo
      String title = '🛒 Đặt hàng thành công!';
      String body = '';
      
      if (items.length == 1) {
        // Nếu chỉ mua 1 sản phẩm
        body = 'Bạn đã đặt thành công "${productNames.first}" với giá ${totalAmount.toStringAsFixed(0)}đ. Đơn hàng #$orderId sẽ được xử lý sớm nhất.';
      } else if (items.length <= 3) {
        // Nếu mua 2-3 sản phẩm
        String productList = productNames.take(items.length - 1).join(', ');
        body = 'Bạn đã đặt thành công $productList và ${productNames.last} với tổng giá ${totalAmount.toStringAsFixed(0)}đ. Đơn hàng #$orderId sẽ được xử lý sớm nhất.';
      } else {
        // Nếu mua nhiều hơn 3 sản phẩm
        String firstProducts = productNames.take(2).join(', ');
        body = 'Bạn đã đặt thành công $firstProducts và ${items.length - 2} sản phẩm khác với tổng giá ${totalAmount.toStringAsFixed(0)}đ. Đơn hàng #$orderId sẽ được xử lý sớm nhất.';
      }

      Map<String, dynamic> data = {
        'orderId': orderId,
        'type': 'order',
        'status': 'created',
        'userId': userId,
        'action': 'product_purchase',
        'totalAmount': totalAmount,
        'itemCount': items.length,
        'productNames': productNames,
        'items': items.map((item) => {
          'productId': item.productId,
          'title': item.title,
          'price': item.price,
          'quantity': item.quantity,
        }).toList(),
      };

      // Lưu notification vào database
      final notification = await notificationRepository.createNotification(
        userId: userId,
        title: title,
        body: body,
        type: NotificationType.order,
        data: data,
      );

      print('Product purchase notification saved with ID: ${notification.id} for user: $userId');

      // Gửi notification khi đặt hàng thành công
      try {
        // Gửi local notification ngay lập tức
        await FirebaseNotificationService.sendInAppNotification(
          title: '🛒 Đặt hàng thành công!',
          body: items.length == 1 
            ? 'Bạn đã đặt thành công "${items.first.title}" với giá ${totalAmount.toStringAsFixed(0)}đ. Đơn hàng #$orderId sẽ được xử lý sớm nhất.'
            : 'Bạn đã đặt thành công ${items.length} sản phẩm với tổng giá ${totalAmount.toStringAsFixed(0)}đ. Đơn hàng #$orderId sẽ được xử lý sớm nhất.',
          data: {
            'orderId': orderId,
            'type': 'order',
            'status': 'created',
            'action': 'product_purchase',
            'totalAmount': totalAmount.toString(),
          },
        );
        
        // Gửi push notification để đảm bảo nhận được khi app ở background
        final fcmToken = await FirebaseMessaging.instance.getToken();
        if (fcmToken != null) {
          await FirebaseNotificationService.sendPushNotification(
            fcmToken: fcmToken,
            title: '🛒 Đặt hàng thành công!',
            body: items.length == 1 
              ? 'Bạn đã đặt thành công "${items.first.title}" với giá ${totalAmount.toStringAsFixed(0)}đ. Đơn hàng #$orderId sẽ được xử lý sớm nhất.'
              : 'Bạn đã đặt thành công ${items.length} sản phẩm với tổng giá ${totalAmount.toStringAsFixed(0)}đ. Đơn hàng #$orderId sẽ được xử lý sớm nhất.',
            data: {
              'orderId': orderId,
              'type': 'order',
              'status': 'created',
              'action': 'product_purchase',
              'totalAmount': totalAmount.toString(),
            },
          );
        }
        
        print('Order success notification sent successfully to user: $userId');
      } catch (e) {
        print('Error sending order notification: $e');
        // Vẫn tiếp tục xử lý đơn hàng ngay cả khi gửi notification thất bại
      }

    } catch (e) {
      print('Error sending product purchase notification: $e');
    }
  }



  /// Cập nhật trạng thái đơn hàng và gửi notification
  Future<void> updateOrderStatus(String orderId, OrderStatus newStatus) async {
    try {
      final userId = AuthenticationRepository.instance.authUser?.uid ?? '';
      if (userId.isEmpty) return;

      await orderRepository.updateOrderStatus(orderId: orderId, status: newStatus);

      // Gửi notification về cập nhật trạng thái
      String statusString = '';
      switch (newStatus) {
        case OrderStatus.processing:
          statusString = 'processing';
          break;
        case OrderStatus.shipped:
          statusString = 'shipped';
          break;
        case OrderStatus.delivered:
          statusString = 'delivered';
          break;
        case OrderStatus.canceled:
          statusString = 'cancelled';
          break;
        default:
          return;
      }

      await sendOrderNotification(
        userId: userId,
        orderId: orderId,
        status: statusString,
      );

    } catch (e) {
      TLoaders.errorSnackBar(title: 'Lỗi', message: 'Không thể cập nhật trạng thái đơn hàng: $e');
    }
  }
}