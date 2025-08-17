import 'package:app_t_shop/features/shop/controllers/order_controller.dart';
import 'package:app_t_shop/features/shop/models/order_model.dart';
import 'package:app_t_shop/features/shop/screens/order/widgets/order_detail.dart';
import 'package:app_t_shop/utils/constants/colors.dart';
import 'package:app_t_shop/utils/popups/loaders.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

class OrderDetailsWrapper extends StatefulWidget {
  final String orderId;

  const OrderDetailsWrapper({super.key, required this.orderId});

  @override
  State<OrderDetailsWrapper> createState() => _OrderDetailsWrapperState();
}

class _OrderDetailsWrapperState extends State<OrderDetailsWrapper> {
  final OrderController _orderController = Get.put(OrderController());
  OrderModel? _order;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadOrderDetails();
  }

  Future<void> _loadOrderDetails() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      // Lấy danh sách đơn hàng của user
      final userOrders = await _orderController.fetchUserOrders();
      
      // Tìm đơn hàng theo orderId
      final order = userOrders.firstWhere(
        (order) => order.id == widget.orderId,
        orElse: () => throw Exception('Không tìm thấy đơn hàng'),
      );

      setState(() {
        _order = order;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
      
      TLoaders.errorSnackBar(
        title: 'Lỗi',
        message: 'Không thể tải chi tiết đơn hàng: $e',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Chi tiết đơn hàng'),
          leading: IconButton(
            icon: const Icon(Iconsax.arrow_left),
            onPressed: () => Get.back(),
          ),
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_error != null || _order == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Chi tiết đơn hàng'),
          leading: IconButton(
            icon: const Icon(Iconsax.arrow_left),
            onPressed: () => Get.back(),
          ),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Iconsax.box_remove,
                size: 80,
                color: TColors.grey,
              ),
              const SizedBox(height: 16),
              Text(
                'Không tìm thấy đơn hàng',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Đơn hàng #${widget.orderId} không tồn tại hoặc đã bị xóa.',
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => Get.back(),
                icon: const Icon(Iconsax.arrow_left),
                label: const Text('Quay lại'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: TColors.primary,
                  foregroundColor: TColors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return OrderDetailScreen(order: _order!);
  }
} 