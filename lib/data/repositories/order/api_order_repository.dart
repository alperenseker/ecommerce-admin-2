import 'package:cwt_ecommerce_admin_panel/data/abstract/api_base_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/order/order_repository.dart';
import 'package:get/get.dart';
import '../../../features/product_management/models/order_model.dart';

class ApiOrderRepository extends TApiRepositoryController<OrderModel>
    implements OrderRepository {

  static ApiOrderRepository get instance => Get.find();
  
  ApiOrderRepository() : super(
    fromJson: (json) => OrderModel.fromJson(json),
    toJson: (order) => order.toJson(),
    getId: (order) => order.orderId,
  );

  @override
  String getEndpoint() => 'order';

  /// Admin: Tüm siparişleri getir (sayfalama ve filtreleme ile)
  @override
  Future<PaginatedOrderResponse> fetchAllOrders({
    int page = 1,
    int pageSize = 20,
    String? status,
    String? paymentStatus,
    String? searchTerm,
    DateTime? startDate,
    DateTime? endDate,
    String? erpSourceId,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        'page': page,
        'pageSize': pageSize,
      };
      
      if (status != null) queryParams['status'] = status;
      if (paymentStatus != null) queryParams['paymentStatus'] = paymentStatus;
      if (searchTerm != null) queryParams['searchTerm'] = searchTerm;
      if (startDate != null) queryParams['startDate'] = startDate.toIso8601String();
      if (endDate != null) queryParams['endDate'] = endDate.toIso8601String();
      // Faz 22 — superAdmin şirket filtresi. Sunucu hem listeyi hem sayfa
      // sayacını aynı koşulla süzüyor.
      if (erpSourceId != null && erpSourceId.isNotEmpty) {
        queryParams['erpSourceId'] = erpSourceId;
      }
      
      final response = await dio.get(
        '${getEndpoint()}/admin/all',
        queryParameters: queryParams,
      );

      if (response.data['Success'] == true) {
        final paginatedResponse = PaginatedOrderResponse.fromJson(response.data['Data']);
/*      print('🎉 [OrderRepository] Orders fetched: ${paginatedResponse.orders.length} items');
        print('📄 [OrderRepository] Total pages: ${paginatedResponse.totalPages}');
        print('📊 [OrderRepository] Total count: ${paginatedResponse.totalCount}'); */
        return paginatedResponse;
      } else {
        print('❌ [OrderRepository] API returned success=false');
        print('💬 Message: ${response.data['Message']}');
        throw response.data['Message'] ?? 'Failed to fetch orders';
      }
    } catch (e) {
      print('💥 [OrderRepository] Exception caught: $e');
      throw handleException(e);
    }
  }

  /// Admin: Sipariş istatistiklerini getir
  @override
  Future<OrderStatistics> fetchStatistics({
    DateTime? startDate,
    DateTime? endDate,
    String? erpSourceId,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      
      if (startDate != null) queryParams['startDate'] = startDate.toIso8601String();
      if (endDate != null) queryParams['endDate'] = endDate.toIso8601String();
      // Faz 24 — superAdmin şirket filtresi (kapsamın üstüne biner).
      if (erpSourceId != null && erpSourceId.isNotEmpty) {
        queryParams['erpSourceId'] = erpSourceId;
      }
      
      final response = await dio.get(
        '${getEndpoint()}/admin/statistics',
        queryParameters: queryParams,
      );

      if (response.data['Success'] == true) {
        return OrderStatistics.fromJson(response.data['Data']);
      } else {
        throw response.data['Message'] ?? 'Failed to fetch statistics';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Kullanıcının siparişlerini getir
  @override
  Future<List<OrderModel>> fetchUserOrders({
    required String userId,
  }) async {
    try {
      final response = await dio.get('${getEndpoint()}/user/$userId');

      if (response.data['Success'] == true) {
        final List<dynamic> ordersJson = response.data['Data'] ?? [];
        return ordersJson.map((json) => OrderModel.fromJson(json)).toList();
      } else {
        throw response.data['Message'] ?? 'Failed to fetch user orders';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Tek bir siparişi getir
  @override
  Future<OrderModel> fetchSingleOrder({
    required String orderId,
  }) async {
    try {
      final response = await dio.get('${getEndpoint()}/$orderId');

      if (response.data['Success'] == true) {
        return OrderModel.fromJson(response.data['Data']);
      } else {
        throw response.data['Message'] ?? 'Failed to fetch order';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Yeni sipariş oluştur
  @override
  Future<OrderModel> createOrder({
    required String userId,
    required String shippingAddressId,
    required String billingAddressId,
    required String paymentMethod,
    String? customerNote,
    String? couponCode,
  }) async {
    try {
      final requestBody = {
        'userId': userId,
        'shippingAddressId': shippingAddressId,
        'billingAddressId': billingAddressId,
        'paymentMethod': paymentMethod,
        'customerNote': customerNote,
        'couponCode': couponCode,
      };

      final response = await dio.post(
        '${getEndpoint()}/create',
        data: requestBody,
      );

      if (response.data['Success'] == true) {
        return OrderModel.fromJson(response.data['Data']);
      } else {
        throw response.data['Message'] ?? 'Failed to create order';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Sipariş durumunu güncelle (status + note ile)
  @override
  Future<OrderModel> updateOrderStatus({
    required String orderId,
    required String newStatus,
    String? note,
  }) async {
    try {
      final response = await dio.put(
        '${getEndpoint()}/update-status',
        data: {
          'orderId': orderId,
          'newStatus': newStatus,
          'note': note,
        },
      );

      print('🔄 [UpdateOrderStatus] API Response: ${response.data}');

      if (response.data['Success'] == true) {
        return OrderModel.fromJson(response.data['Data']);
      } else {
        throw response.data['message'] ?? 'Failed to update order status';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Sadece sipariş durumunu güncelle (Flutter uyumlu - PATCH)
  @override
  Future<OrderModel> updateOrderStatusOnly({
    required String orderId,
    required String orderStatus,
  }) async {
    try {
      final response = await dio.patch(
        '${getEndpoint()}/$orderId/status',
        data: {
          'orderStatus': orderStatus,
        },
      );

      if (response.data['Success'] == true) {
        return OrderModel.fromJson(response.data['Data']);
      } else {
        throw response.data['Message'] ?? 'Failed to update order status';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Sadece ödeme durumunu güncelle (Flutter uyumlu - PATCH)
  @override
  Future<OrderModel> updatePaymentStatus({
    required String orderId,
    required String paymentStatus,
  }) async {
    try {
      final response = await dio.patch(
        '${getEndpoint()}/$orderId/payment-status',
        data: {
          'paymentStatus': paymentStatus,
        },
      );

      if (response.data['Success'] == true) {
        return OrderModel.fromJson(response.data['Data']);
      } else {
        throw response.data['Message'] ?? 'Failed to update payment status';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Kargo bilgilerini güncelle
  @override
  Future<OrderModel> updateTrackingInfo({
    required String orderId,
    required String shippingCompany,
    required String trackingNumber,
  }) async {
    try {
      final response = await dio.put(
        '${getEndpoint()}/$orderId/tracking',
        data: {
          'shippingCompany': shippingCompany,
          'trackingNumber': trackingNumber,
        },
      );

      if (response.data['Success'] == true) {
        return OrderModel.fromJson(response.data['Data']);
      } else {
        throw response.data['Message'] ?? 'Failed to update tracking info';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Siparişi sil (soft delete - cancelled olarak işaretler)
  @override
  Future<void> deleteOrder({
    required String orderId,
  }) async {
    try {
      final response = await dio.delete('${getEndpoint()}/$orderId');

      if (response.data['Success'] != true) {
        throw response.data['Message'] ?? 'Failed to delete order';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Sipariş ara
  @override
  Future<List<OrderModel>> searchOrders(String query) async {
    try {
      final queryParams = {
        'query': query,
        'limit': 20,
      };
      
      final response = await dio.get(
        '${getEndpoint()}/search',
        queryParameters: queryParams,
      );

      if (response.data['Success'] == true) {
        final List<dynamic> ordersJson = response.data['Data'] ?? [];
        return ordersJson.map((json) => OrderModel.fromJson(json)).toList();
      } else {
        throw response.data['Message'] ?? 'Failed to search orders';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Duruma göre siparişleri getir
  @override
  Future<List<OrderModel>> fetchOrdersByStatus(String status) async {
    try {
      final queryParams = {
        'status': status,
        'limit': 20,
      };
      
      final response = await dio.get(
        '${getEndpoint()}/by-status',
        queryParameters: queryParams,
      );

      if (response.data['Success'] == true) {
        final List<dynamic> ordersJson = response.data['Data'] ?? [];
        return ordersJson.map((json) => OrderModel.fromJson(json)).toList();
      } else {
        throw response.data['Message'] ?? 'Failed to fetch orders by status';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Tarih aralığına göre siparişleri getir
  @override
  Future<List<OrderModel>> fetchOrdersByDateRange({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final queryParams = {
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
      };
      
      final response = await dio.get(
        '${getEndpoint()}/by-date-range',
        queryParameters: queryParams,
      );

      if (response.data['Success'] == true) {
        final List<dynamic> ordersJson = response.data['Data'] ?? [];
        return ordersJson.map((json) => OrderModel.fromJson(json)).toList();
      } else {
        throw response.data['Message'] ?? 'Failed to fetch orders by date range';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Siparişe aktivite ekle
  @override
  Future<void> addOrderActivity({
    required String orderId,
    required String note,
    String? changedBy,
  }) async {
    try {
      final response = await dio.post(
        '${getEndpoint()}/$orderId/activity',
        data: {
          'note': note,
          'changedBy': changedBy ?? 'system',
        },
      );

      if (response.data['Success'] != true) {
        throw response.data['Message'] ?? 'Failed to add activity';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Sipariş geçmişini getir
  @override
  Future<List<OrderStatusHistory>> fetchOrderHistory({
    required String orderId,
  }) async {
    try {
      final response = await dio.get('${getEndpoint()}/$orderId/history');

      if (response.data['Success'] == true) {
        final List<dynamic> historyJson = response.data['Data'] ?? [];
        return historyJson.map((json) => OrderStatusHistory.fromJson(json)).toList();
      } else {
        throw response.data['Message'] ?? 'Failed to fetch order history';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  // Sipariş durumunu güncelle (userId ile - YENİ)
  @override
  Future<OrderModel> updateOrderStatusWithUser({
    required String orderId,
    required String newStatus,
    required String changedByUserId,
    String? note,
  }) async {
    try {
      final response = await dio.put(
        '${getEndpoint()}/$orderId/status-with-user',
        data: {
          'newStatus': newStatus,
          'changedByUserId': changedByUserId,
          'note': note,
        },
      );
      
      if (response.data['Success'] == true) {
        return OrderModel.fromJson(response.data['Data']);
      } else {
        throw response.data['Message'] ?? 'Failed to update order status';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Detaylı sipariş geçmişini getir (kullanıcı bilgileriyle - YENİ)
  @override
  Future<List<OrderStatusHistoryDetailed>> fetchOrderHistoryDetailed({
    required String orderId,
  }) async {
    try {
      final response = await dio.get('${getEndpoint()}/$orderId/history-detailed');

      //print('📜 [FetchOrderHistoryDetailed] API Response: ${response.data}');

      if (response.data['Success'] == true) {
        final List<dynamic> historyJson = response.data['Data'] ?? [];
        return historyJson.map((json) => OrderStatusHistoryDetailed.fromJson(json)).toList();
      } else {
        throw response.data['Message'] ?? 'Failed to fetch detailed order history';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  /// Siparişi tamamen güncelle (ürünler, fiyatlar vs. - YENİ)
  @override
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
  }) async {
    try {
      final requestBody = {
        'subtotal': subtotal,
        'totalVat': totalVat,
        'shippingCost': shippingCost,
        'discountAmount': discountAmount,
        'totalAmount': totalAmount,
        'updatedByUserId': updatedByUserId,
        'customerNote': customerNote,
        'adminNote': adminNote,
        'items': items?.map((item) => item.toJson()).toList(),
      };

      print('📦 [UpdateOrderFull] Request: $requestBody');

      final response = await dio.put(
        '${getEndpoint()}/$orderId/update-full',
        data: requestBody,
      );

      if (response.data['Success'] == true) {
        print('✅ [UpdateOrderFull] Order updated successfully');
        return OrderModel.fromJson(response.data['Data']);
      } else {
        throw response.data['Message'] ?? 'Failed to update order';
      }
    } catch (e) {
      throw handleException(e);
    }
  }
    @override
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
  }) async {
    try {
      final requestBody = <String, dynamic>{
        'updatedByUserId': updatedByUserId,
        'autoRecalculate': autoRecalculate,
        if (adminNote != null) 'adminNote': adminNote,
        if (subtotal != null) 'subtotal': subtotal,
        if (totalVat != null) 'totalVat': totalVat,
        if (shippingCost != null) 'shippingCost': shippingCost,
        if (discountAmount != null) 'discountAmount': discountAmount,
        if (totalAmount != null) 'totalAmount': totalAmount,
        if (items != null)
          'items': items.map((item) => item.toJson()).toList(),
      };
 
      final response = await dio.put(
        '${getEndpoint()}/$orderId/edit-free',
        data: requestBody,
      );
 
      if (response.data['Success'] == true) {
        return OrderModel.fromJson(response.data['Data']);
      } else {
        throw response.data['Message'] ?? 'Failed to update order';
      }
    } catch (e) {
      throw handleException(e);
    }
  }
}

// Paginated Response Model
class PaginatedOrderResponse {
  final List<OrderModel> orders;
  final int currentPage;
  final int pageSize;
  final int totalCount;
  final int totalPages;
  final bool hasPreviousPage;
  final bool hasNextPage;

  PaginatedOrderResponse({
    required this.orders,
    required this.currentPage,
    required this.pageSize,
    required this.totalCount,
    required this.totalPages,
    required this.hasPreviousPage,
    required this.hasNextPage,
  });

  factory PaginatedOrderResponse.fromJson(Map<String, dynamic> json) {
    return PaginatedOrderResponse(
      orders: (json['Orders'] as List?)
              ?.map((order) => OrderModel.fromJson(order))
              .toList() ??
          [],
      currentPage: json['CurrentPage'] ?? 1,
      pageSize: json['PageSize'] ?? 20,
      totalCount: json['TotalCount'] ?? 0,
      totalPages: json['TotalPages'] ?? 0,
      hasPreviousPage: _parseBool(json['HasPreviousPage']),
      hasNextPage: _parseBool(json['HasNextPage']),
    );
  }

  // Helper method: bool veya String'i güvenli şekilde parse et
  static bool _parseBool(dynamic value) {
    if (value == null) return false;
    if (value is bool) return value;
    if (value is String) return value.toLowerCase() == 'true';
    return false;
  }
}

// Order Statistics Model
class OrderStatistics {
  final int totalOrders;
  final int pendingOrders;
  final int processingOrders;
  final int shippedOrders;
  final int deliveredOrders;
  final int cancelledOrders;
  final double totalRevenue;
  final double paidRevenue;
  final double averageOrderValue;

  OrderStatistics({
    required this.totalOrders,
    required this.pendingOrders,
    required this.processingOrders,
    required this.shippedOrders,
    required this.deliveredOrders,
    required this.cancelledOrders,
    required this.totalRevenue,
    required this.paidRevenue,
    required this.averageOrderValue,
  });

  factory OrderStatistics.fromJson(Map<String, dynamic> json) {
    return OrderStatistics(
      totalOrders: json['totalOrders'] ?? 0,
      pendingOrders: json['pendingOrders'] ?? 0,
      processingOrders: json['processingOrders'] ?? 0,
      shippedOrders: json['shippedOrders'] ?? 0,
      deliveredOrders: json['deliveredOrders'] ?? 0,
      cancelledOrders: json['cancelledOrders'] ?? 0,
      totalRevenue: OrderModel.parseDouble(json['totalRevenue']),
      paidRevenue: OrderModel.parseDouble(json['paidRevenue']),
      averageOrderValue: OrderModel.parseDouble(json['averageOrderValue']),
    );
  }
}

// Order Status History Model
class OrderStatusHistory {
  final String historyId;
  final String orderId;
  final String? oldStatus;
  final String newStatus;
  final String? changedBy;
  final String? note;
  final DateTime createdAt;

  OrderStatusHistory({
    required this.historyId,
    required this.orderId,
    this.oldStatus,
    required this.newStatus,
    this.changedBy,
    this.note,
    required this.createdAt,
  });

  factory OrderStatusHistory.fromJson(Map<String, dynamic> json) {
    return OrderStatusHistory(
      historyId: json['historyId'] ?? json['historyid'] ?? '',
      orderId: json['orderId'] ?? json['orderid'] ?? '',
      oldStatus: json['oldStatus'] ?? json['oldstatus'],
      newStatus: json['newStatus'] ?? json['newstatus'] ?? '',
      changedBy: json['changedBy'] ?? json['changedby'],
      note: json['note'],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
    );
  }
}

// Order Status History Detailed Model (Kullanıcı bilgileriyle)
class OrderStatusHistoryDetailed {
  final String historyId;
  final String orderId;
  final String? oldStatus;
  final String newStatus;
  final String? changedBy;
  final String? note;
  final DateTime createdAt;
  final UserBasicInfo? changedByUser;

  OrderStatusHistoryDetailed({
    required this.historyId,
    required this.orderId,
    this.oldStatus,
    required this.newStatus,
    this.changedBy,
    this.note,
    required this.createdAt,
    this.changedByUser,
  });

  factory OrderStatusHistoryDetailed.fromJson(Map<String, dynamic> json) {
    return OrderStatusHistoryDetailed(
      historyId: json['historyId'] ?? json['HistoryId'] ?? '',
      orderId: json['orderId'] ?? json['OrderId'] ?? '',
      oldStatus: json['oldStatus'] ?? json['OldStatus'],
      newStatus: json['newStatus'] ?? json['NewStatus'] ?? '',
      changedBy: json['changedBy'] ?? json['ChangedBy'],
      note: json['note'] ?? json['Note'],
      createdAt: json['createdAt'] != null || json['CreatedAt'] != null
          ? DateTime.parse(json['createdAt'] ?? json['CreatedAt'])
          : DateTime.now(),
      changedByUser: json['changedByUser'] != null || json['ChangedByUser'] != null
          ? UserBasicInfo.fromJson(json['changedByUser'] ?? json['ChangedByUser'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'historyId': historyId,
      'orderId': orderId,
      'oldStatus': oldStatus,
      'newStatus': newStatus,
      'changedBy': changedBy,
      'note': note,
      'createdAt': createdAt.toIso8601String(),
      'changedByUser': changedByUser?.toJson(),
    };
  }
}

// User Basic Info Model
class UserBasicInfo {
  final String userId;
  final String name;
  final String surname;
  final String email;

  UserBasicInfo({
    required this.userId,
    required this.name,
    required this.surname,
    required this.email,
  });

  factory UserBasicInfo.fromJson(Map<String, dynamic> json) {
    return UserBasicInfo(
      userId: json['userId'] ?? json['UserId'] ?? '',
      name: json['name'] ?? json['Name'] ?? '',
      surname: json['surname'] ?? json['Surname'] ?? '',
      email: json['email'] ?? json['Email'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'name': name,
      'surname': surname,
      'email': email,
    };
  }

  String get fullName => '$name $surname';
}

// Update Order Item Request Model
class UpdateOrderItemRequest {
  final String productId;
  final String productSnapshot;
  final int quantity;
  final double unitPrice;
  final String vatRate;
  final double totalPrice;
  final double totalVat;

  UpdateOrderItemRequest({
    required this.productId,
    required this.productSnapshot,
    required this.quantity,
    required this.unitPrice,
    required this.vatRate,
    required this.totalPrice,
    required this.totalVat,
  });

  factory UpdateOrderItemRequest.fromJson(Map<String, dynamic> json) {
    return UpdateOrderItemRequest(
      productId: json['productId'] ?? json['ProductId'] ?? '',
      productSnapshot: json['productSnapshot'] ?? json['ProductSnapshot'] ?? '{}',
      quantity: json['quantity'] ?? json['Quantity'] ?? 0,
      unitPrice: OrderModel.parseDouble(json['unitPrice'] ?? json['UnitPrice']),
      vatRate: json['vatRate'] ?? json['VatRate'] ?? '16',
      totalPrice: OrderModel.parseDouble(json['totalPrice'] ?? json['TotalPrice']),
      totalVat: OrderModel.parseDouble(json['totalVat'] ?? json['TotalVat']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'productSnapshot': productSnapshot,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'vatRate': vatRate,
      'totalPrice': totalPrice,
      'totalVat': totalVat,
    };
  }
}


class FreeEditOrderItem {
  final String? productId;
  final String? erpProductId;
  final String productSnapshot;
  final int quantity;
  final double unitPrice;
  final String vatRate;
  final double totalPrice;
  final double totalVat;
 
  FreeEditOrderItem({
    this.productId,
    this.erpProductId,
    required this.productSnapshot,
    required this.quantity,
    required this.unitPrice,
    required this.vatRate,
    required this.totalPrice,
    required this.totalVat,
  });
 
  Map<String, dynamic> toJson() => {
        'productId': productId ?? '',
        'erpProductId': erpProductId,
        'productSnapshot': productSnapshot,
        'quantity': quantity,
        'unitPrice': unitPrice,
        'vatRate': vatRate,
        'totalPrice': totalPrice,
        'totalVat': totalVat,
      };
}
