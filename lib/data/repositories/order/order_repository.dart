import 'package:cwt_ecommerce_admin_panel/data/abstract/base_repository.dart';
import '../../../features/product_management/models/order_model.dart';
import 'api_order_repository.dart';

abstract class OrderRepository
    implements TBaseRepositoryController<OrderModel> {

  /// Admin: tüm siparişler (pagination + filtre)
  ///
  /// [erpSourceId] **superAdmin'in şirket seçicisidir** (Faz 22). Normal
  /// adminde gönderilmez: onun daralması sunucudaki kapsamdan gelir, panelden
  /// değil. Kapsam dışı bir şirket gönderilirse API **404** döner.
  Future<PaginatedOrderResponse> fetchAllOrders({
    int page = 1,
    int pageSize = 20,
    String? status,
    String? paymentStatus,
    String? searchTerm,
    DateTime? startDate,
    DateTime? endDate,
    String? erpSourceId,
  });

  /// Sipariş istatistikleri
  ///
  /// Faz 24: [erpSourceId] superAdmin'in şirket seçicisidir
  /// (`AppScopeController.filterSourceId`); kapsamın yerine geçmez, üstüne
  /// biner. Panelde bugün çağıran yok — dashboard `order-stats` uçlarını
  /// kullanıyor — ama imza diğer okuma yollarıyla aynı kalsın diye eklendi.
  Future<OrderStatistics> fetchStatistics({
    DateTime? startDate,
    DateTime? endDate,
    String? erpSourceId,
  });

  /// Kullanıcı siparişleri
  Future<List<OrderModel>> fetchUserOrders({
    required String userId,
  });

  /// Tek sipariş
  Future<OrderModel> fetchSingleOrder({
    required String orderId,
  });

  /// Sipariş oluştur
  Future<OrderModel> createOrder({
    required String userId,
    required String shippingAddressId,
    required String billingAddressId,
    required String paymentMethod,
    String? customerNote,
    String? couponCode,
  });

  /// Sipariş durumu (status + note)
  Future<OrderModel> updateOrderStatus({
    required String orderId,
    required String newStatus,
    String? note,
  });

  /// Sadece status
  Future<OrderModel> updateOrderStatusOnly({
    required String orderId,
    required String orderStatus,
  });

  /// Sadece payment status
  Future<OrderModel> updatePaymentStatus({
    required String orderId,
    required String paymentStatus,
  });

  /// Kargo bilgisi
  Future<OrderModel> updateTrackingInfo({
    required String orderId,
    required String shippingCompany,
    required String trackingNumber,
  });

  /// Sipariş sil (soft delete)
  Future<void> deleteOrder({
    required String orderId,
  });

  /// Sipariş ara - İmza düzeltildi: named parameters yerine positional
  Future<List<OrderModel>> searchOrders(String query);

  /// Duruma göre siparişler - İmza düzeltildi: named parameters yerine positional
  Future<List<OrderModel>> fetchOrdersByStatus(String status);

  /// Tarih aralığı
  Future<List<OrderModel>> fetchOrdersByDateRange({
    required DateTime startDate,
    required DateTime endDate,
  });

  /// Aktivite ekle
  Future<void> addOrderActivity({
    required String orderId,
    required String note,
    String? changedBy,
  });

  /// Sipariş geçmişi
  Future<List<OrderStatusHistory>> fetchOrderHistory({
    required String orderId,
  });

  /// Sipariş durumunu güncelle (userId ile)
  Future<OrderModel> updateOrderStatusWithUser({
    required String orderId,
    required String newStatus,
    required String changedByUserId,
    String? note,
  });

  /// Detaylı sipariş geçmişini getir (kullanıcı bilgileriyle)
  Future<List<OrderStatusHistoryDetailed>> fetchOrderHistoryDetailed({
    required String orderId,
  });

  /// Siparişi tamamen güncelle (ürünler, fiyatlar vs.)
  Future<OrderModel> updateOrderFull({
    required String orderId,
    required double subtotal,
    required double totalVat,
    required double shippingCost,
    required double discountAmount,
    required double totalAmount,
    required String updatedByUserId,
    String? customerNote,
    String? adminNote,
    List<UpdateOrderItemRequest>? items,
  });

  Future<OrderModel> freeEditOrder({
    required String orderId,
    required String updatedByUserId,
    String? adminNote,
    double? subtotal,
    double? totalVat,
    double? shippingCost,
    double? discountAmount,
    double? totalAmount,
    bool autoRecalculate = false,
    List<FreeEditOrderItem>? items,
  });
}