import 'package:cwt_ecommerce_admin_panel/data/repositories/address/address_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/order/order_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import 'package:t_utils/t_utils.dart';

import '../../../../data/repositories/authentication/authentication_repository.dart';
import '../../../../data/repositories/order/api_order_repository.dart';
import '../../../../data/services/notification/notification_model.dart';
import '../../../../routes/routes.dart';

import '../../../../utils/constants/text_strings.dart';
import '../../../promotion_management/controllers/notification/notification_controller.dart';
import '../../models/order_model.dart';
import 'order_controller.dart';

class OrderDetailController extends GetxController {
  static OrderDetailController get instance => Get.find();
  
  final AuthenticationRepository authenticationRepository = Get.find<AuthenticationRepository>();

  final orderId = ''.obs;
  final isLoading = false.obs;
  Rx<OrderModel> order = OrderModel.empty().obs;
  
  // Order history listesi
  final RxList<OrderStatusHistory> orderHistory = <OrderStatusHistory>[].obs;
  final RxList<OrderStatusHistoryDetailed> orderHistoryDetailed = <OrderStatusHistoryDetailed>[].obs;
  final isLoadingHistory = false.obs;
  final isLoadingHistoryInDetail = false.obs;
  final isLoadingAddress = false.obs;

  RxBool statusLoader = false.obs;
  var selectedStatus = ''.obs; // String olarak değiştirdim
  final orderRepository = Get.find<OrderRepository>();
  //final notificationController = Get.put(NotificationController());
  final addressRepository = Get.find<AddressRepository>();
  final orderController = Get.find<OrderController>();

  @override
  void onInit() {
    super.onInit();
    
    if (Get.arguments is OrderModel) {
      order.value = Get.arguments;
    }
    orderId.value = Get.parameters['id'] ?? '';

    init();
  }
  
  /// Init Data
  Future<void> init() async {
    try {
      // Fetch record if argument was null
      if (order.value.orderId.isEmpty) {
        if (orderId.value.isEmpty) {
          Get.offNamed(TRoutes.orders);
          return;
        }

        isLoading.value = true;
        order.value = await orderRepository.fetchSingleItem(orderId.value);
        isLoading.value = false;
      }

      // Always (re)load history & addresses for the resolved order so the view
      // reflects the currently selected order — not a previously opened one.
      await fetchOrderHistory();
      await getCustomerAddresses();
      await fetchOrderHistoryInDetail();

      selectedStatus.value = order.value.orderStatus ?? 'pending';
    } catch (e) {
      if (kDebugMode) printError(info: e.toString());
      // Faz 22: kapsam dışı sipariş API'de 404 dönüyor (karar K8). Depo bunu
      // "Kayıt bulunamadı"ya çeviriyor; teknik hata metnini ezmeyelim.
      TLoaders.errorSnackBar(
        title: TTexts.ohSnap.tr,
        message: e is String ? e : TTexts.unableToFetchOrderDetails.tr,
      );
    }
  }

  /// Fetch Order History
  Future<void> fetchOrderHistory() async {
    try {
      isLoadingHistory.value = true;
      orderHistory.value = await orderRepository.fetchOrderHistory(
        orderId: order.value.orderId,
      );
    } catch (e) {
      if (kDebugMode) printError(info: 'Failed to fetch order history: ${e.toString()}');
    } finally {
      isLoadingHistory.value = false;
    }
  }

  /// Fetch Order History
  Future<void> fetchOrderHistoryInDetail() async {
    try {
      isLoadingHistoryInDetail.value = true;
      orderHistoryDetailed.value = await orderRepository.fetchOrderHistoryDetailed(
        orderId: order.value.orderId,
      );
    } catch (e) {
      if (kDebugMode) printError(info: 'Failed to fetch order history: ${e.toString()}');
    } finally {
      isLoadingHistoryInDetail.value = false;
    }
  }

  Future<void> getCustomerAddresses() async {
    try {
      isLoadingAddress.value = true;

      final addresses = await addressRepository.fetchUserAddresses(order.value.userId);

      final shippingAddress = addresses.firstWhereOrNull(
        (address) => address.addressType.toLowerCase() == 'shipping' && address.isDefault,
      );

      final billingAddress = addresses.firstWhereOrNull(
        (address) => address.addressType.toLowerCase() == 'billing' && address.isDefault,
      );

      order.value = order.value.copyWith(
        shippingAddress: shippingAddress,
        billingAddress: billingAddress,
      );

      order.refresh();

    } catch (e) {
      TLoaders.errorSnackBar(title: TTexts.ohSnap.tr, message: e.toString());
    } finally {
      isLoadingAddress.value = false;
    }
  }

  Future<void> updateOrderStatus() async {
    try {
      statusLoader.value = true;
      print('🔄 [1] statusLoader started');

      if (order.value.orderStatus == selectedStatus.value) {
        print('⚠️ [2] Same status, returning');
        TLoaders.warningSnackBar(
          title: TTexts.invalidStatus.tr,
          message: 'Status is already ${selectedStatus.value}',
        );
        statusLoader.value = false;
        return;
      }
      print('🔄 [3] Status check passed. From: ${order.value.orderStatus} -> To: ${selectedStatus.value}');

      if (!_isValidStatusTransition(order.value.orderStatus ?? 'pending', selectedStatus.value)) {
        print('❌ [4] Invalid transition blocked!');
        statusLoader.value = false;
        TLoaders.warningSnackBar(
            title: TTexts.invalidStatus.tr,
            message: 'Cannot move from ${order.value.orderStatus} to ${selectedStatus.value}');
        return; // ⚠️ statusLoader.value = false; EKSİK BURADA!
      }
      print('🔄 [5] Transition valid');

      final previousStatus = order.value.orderStatus ?? 'unknown';
      final activityMessage =
          'Order status changed from ${_capitalize(previousStatus)} to ${_capitalize(selectedStatus.value)}';
      print('🔄 [6] Calling API...');

      final updatedOrder = await orderRepository.updateOrderStatusWithUser(
        orderId: order.value.orderId,
        newStatus: selectedStatus.value,
        changedByUserId: authenticationRepository.authUser!.id,
        note: activityMessage,
      );
      
      print('✅ [7] API returned: ${updatedOrder.orderStatus}');
      print('🔍 [7.5] order.value BEFORE assign: ${order.value.orderStatus}');
      order.value = updatedOrder;
      order.refresh();

      print('🔄 [8] Local order updated');
      print('🔍 [8.5] order.value AFTER assign: ${order.value.orderStatus}');

      await fetchOrderHistory();
      print('🔄 [9] History fetched');

      try {
        await _notifyUserOfStatusChange(updatedOrder);
      } catch (e) {
        print('⚠️ [10] Notification failed: $e');
      }

      try {
        orderController.updateItemFromLists(updatedOrder);
        print('✅ [11] Order controller updated');
      } catch (e) {
        print('⚠️ [11] OrderController not found: $e');
      }

      orderController.filteredItems.refresh();
      update();

      TLoaders.successSnackBar(title: TTexts.success.tr, message: TTexts.orderStatusUpdated.tr);
    } catch (e, stackTrace) {
      print('❌ [CATCH] Error: $e');
      print('❌ [STACK] $stackTrace');
      TLoaders.warningSnackBar(title: TTexts.error.tr, message: e.toString());
    } finally {
      print('🔄 [FINALLY] statusLoader stopped');
      statusLoader.value = false;
    }
  }
  
  /// Check if the status transition is valid
  bool _isValidStatusTransition(String currentStatus, String newStatus) {
    final validTransitions = {
      'pending': ['processing', 'shipped', 'cancelled'],
      'processing': ['shipped', 'cancelled'],
      'shipped': ['delivered', 'refunded'],
      'delivered': ['cancelled'],
      'cancelled': ['refunded'],
      'refunded': [],
    };

    return validTransitions[currentStatus]?.contains(newStatus) ?? false;
  }

  /// Capitalize the first letter of a string
  String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }

  /// Handle specific status logic, such as refunds
 /*
  Future<void> _handleSpecificStatusLogic(String status, OrderModel order) async {
    if (status == 'refunded') {
      // Handle refund logic (e.g., trigger refund process)
      await _processRefund(order);
    }
  }

  /// Process refund for an order
  Future<void> _processRefund(OrderModel order) async {
    // Add logic to process refund (e.g., via payment gateway API)
    try {
      // Assume _refundPayment is a function that handles refund via your payment gateway
      // await paymentGateway.refundPayment(order.paymentId);
      TLoaders.successSnackBar(title: 'Refunded', message: 'Order has been refunded successfully.');
    } catch (e) {
      TLoaders.warningSnackBar(title: 'Refund Failed', message: 'Error processing the refund: $e');
    }
  }
*/
  // ─── FREE EDIT ────────────────────────────────────────────────────────────

  /// Sipariş üzerinde serbest düzenleme yapar (sadece pending durumunda).
  /// [editedItems] null ise mevcut items korunur.
  Future<void> freeEditOrder({
    required List<FreeEditOrderItem>? editedItems,
    double? shippingCost,
    double? discountAmount,
    String? adminNote,
    bool autoRecalculate = true,
  }) async {
    try {
      isLoading.value = true;

      final updatedOrder = await orderRepository.freeEditOrder(
        orderId: order.value.orderId,
        updatedByUserId: authenticationRepository.authUser!.id,
        adminNote: adminNote,
        shippingCost: shippingCost,
        discountAmount: discountAmount,
        autoRecalculate: autoRecalculate,
        items: editedItems,
      );

      order.value = updatedOrder;
      order.refresh();

      await fetchOrderHistoryInDetail();

      try {
        orderController.updateItemFromLists(updatedOrder);
      } catch (_) {}

      TLoaders.successSnackBar(
        title: TTexts.success.tr,
        message: 'Order updated successfully',
      );
    } catch (e) {
      TLoaders.warningSnackBar(title: TTexts.error.tr, message: e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────

  /// Notify the user of the order status change (optional, for notifications or emails)
  Future<void> _notifyUserOfStatusChange(OrderModel order) async {
    try {

      final notificationController = Get.isRegistered<NotificationController>()
        ? Get.find<NotificationController>()
        : Get.put(NotificationController());

      // Send push notification or email based on the status change
      final newRecord = NotificationModel(
        id: '',
        title: _generateNotificationTitle(order.orderStatus ?? 'pending'),
        body: _generateNotificationMessage(order),
        senderId: Get.find<AuthenticationRepository>().authUser?.id ?? '',
        recipientIds: [order.userId],
        type: 'Order Update ${order.orderId}',
        routeId: order.orderId,
        isBroadcast: true,
        route: AppRoutes.orderDetail,
        seenBy: {},
        seenAt: null,
        createdAt: DateTime.now(),
      );

      // Call Repository to Create New Notification
      newRecord.id = await notificationController.notificationRepository.addNewItem(newRecord);

      // Update All Data list
      notificationController.insertItemAtStartInLists(newRecord);
    } catch (e) {
      if (kDebugMode) printError(info: 'Failed to send notification: ${e.toString()}');
    }
  }

  /// Generate a professional title based on the order status
  String _generateNotificationTitle(String status) {
    switch (status) {
      case 'pending':
        return TTexts.orderReceivedAwaitingProcessing.tr;
      case 'processing':
        return TTexts.orderUpdateNowProcessing.tr;
      case 'shipped':
        return TTexts.orderShippedOnItsWay.tr;
      case 'delivered':
        return TTexts.orderDeliveredEnjoy.tr;
      case 'cancelled':
        return TTexts.orderCanceledSorry.tr;
      case 'refunded':
        return TTexts.refundProcessed.tr;
      default:
        return TTexts.orderUpdate.tr;
    }
  }

  /// Generate a detailed and professional message for the notification
  String _generateNotificationMessage(OrderModel order) {
    switch (order.orderStatus) {
      case 'pending':
        return 'We have received your order #${order.orderNumber}. It is now pending and will be processed soon. Thank you for shopping with us!';
      case 'processing':
        return 'Good news! Your order #${order.orderNumber} is now being processed. We will notify you once its shipped.';
      case 'shipped':
        return 'Your order #${order.orderNumber} has been shipped! It is on the way and will arrive soon. You can track it from your account.';
      case 'delivered':
        return 'Your order #${order.orderNumber} has been delivered! We hope you enjoy your purchase. Feel free to leave feedback.';
      case 'cancelled':
        return 'Unfortunately, your order #${order.orderNumber} has been canceled. If you have any questions, please contact our support team.';
      case 'refunded':
        return 'Your refund for order #${order.orderNumber} has been processed. It may take a few business days to appear in your account.';
      default:
        return 'Your order #${order.orderNumber} has been updated. Check your account for more details.';
    }
  }
}