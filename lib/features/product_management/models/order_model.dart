import 'dart:convert';

import '../../personalization/models/address_model.dart';

class OrderModel {
  // Temel bilgiler
  final String orderId;
  final String userId;
  final String orderNumber;
  
  // Fiyat bilgileri
  final double subtotal;
  final double totalVat;
  final double shippingCost;
  final double discountAmount;
  final double totalAmount;
  
  // Adres bilgileri
  final String? shippingAddressId;
  final String? billingAddressId;
  final String? shippingAddressSnapshot;
  final String? billingAddressSnapshot;
  final AddressModel? shippingAddress;
  final AddressModel? billingAddress;
  
  // Ödeme bilgileri
  final String? paymentMethod;
  final String? paymentStatus;
  final DateTime? paidAt;
  
  // Sipariş durumu
  final String? orderStatus;
  
  // Kargo bilgileri
  final String? shippingCompany;
  final String? trackingNumber;
  final DateTime? shippedAt;
  final DateTime? deliveredAt;
  
  // Notlar
  final String? customerNote;
  final String? adminNote;
  
  // İptal bilgileri
  final DateTime? cancelledAt;
  final String? cancelReason;
  
  // Kupon
  final String? couponCode;
  
  // ERP entegrasyonu
  //
  // Faz 17'den beri **tek değer**: siparişin kendi 1C'sinden dönen numara.
  // Tarihsel kayıtlarda `fores:123|foral:456` biçimi olabilir — ham metin
  // olarak gösteriliyor, ayrıştırılmıyor.
  final String? erpOrderId;
  final String? erpSyncStatus;
  final DateTime? erpSyncedAt;

  // ── Faz 16/22: sipariş grubu ve şirket ────────────────────────────────────
  // Bir checkout = bir grup + şirket başına bir sipariş. Aşağıdaki alanların
  // hepsi API'de **isteğe bağlıdır**: eski API (ya da eski, şirketsiz sipariş)
  // bunları hiç döndürmez ve model bu yüzden çökmemelidir.

  /// Siparişin ait olduğu checkout grubu (`orders.group_id`).
  final String? groupId;

  /// Grubun numarası (`ORD-20260825-00001`). Sipariş numarası bunun
  /// `-{groupSeq}` ekli hâlidir.
  final String? groupNumber;

  /// Grup içindeki sıra (1..N).
  final int? groupSeq;

  /// Siparişin şirketi. Eski (`is_legacy`) siparişlerde **null**.
  final String? erpSourceId;
  final String? erpSourceCode;
  final String? erpSourceName;

  /// Grupta kaç sipariş var. **Kardeş siparişlerden dönen tek bilgi budur**:
  /// numaraları, tutarları ve kalemleri API bilerek döndürmüyor (izolasyon).
  final int? groupOrderCount;
  
  // Tarih bilgileri
  final DateTime createdAt;
  final DateTime updatedAt;
  
  // İlişkisel veriler
  final List<OrderItemModel> items;

  OrderModel({
    required this.orderId,
    required this.userId,
    required this.orderNumber,
    required this.subtotal,
    required this.totalVat,
    required this.shippingCost,
    required this.discountAmount,
    required this.totalAmount,
    this.shippingAddressId,
    this.billingAddressId,
    this.shippingAddressSnapshot,
    this.billingAddressSnapshot,
    this.shippingAddress,
    this.billingAddress,
    this.paymentMethod,
    this.paymentStatus,
    this.paidAt,
    this.orderStatus,
    this.shippingCompany,
    this.trackingNumber,
    this.shippedAt,
    this.deliveredAt,
    this.customerNote,
    this.adminNote,
    this.cancelledAt,
    this.cancelReason,
    this.couponCode,
    this.erpOrderId,
    this.erpSyncStatus,
    this.erpSyncedAt,
    this.groupId,
    this.groupNumber,
    this.groupSeq,
    this.erpSourceId,
    this.erpSourceCode,
    this.erpSourceName,
    this.groupOrderCount,
    required this.createdAt,
    required this.updatedAt,
    this.items = const [],
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    try {
      return OrderModel(
        orderId: json['OrderId'] ?? json['orderId'] ?? json['orderid'] ?? '',
        userId: json['UserId'] ?? json['userId'] ?? json['userid'] ?? '',
        orderNumber: json['OrderNumber'] ?? json['orderNumber'] ?? json['ordernumber'] ?? '',
        subtotal: parseDouble(json['Subtotal'] ?? json['subtotal']),
        totalVat: parseDouble(json['TotalVat'] ?? json['totalVat'] ?? json['totalvat']),
        shippingCost: parseDouble(json['ShippingCost'] ?? json['shippingCost'] ?? json['shippingcost']),
        discountAmount: parseDouble(json['DiscountAmount'] ?? json['discountAmount'] ?? json['discountamount']),
        totalAmount: parseDouble(json['TotalAmount'] ?? json['totalAmount'] ?? json['totalamount']),
        shippingAddressId: json['ShippingAddressId'] ?? json['shippingAddressId'] ?? json['shippingaddressid'],
        billingAddressId: json['BillingAddressId'] ?? json['billingAddressId'] ?? json['billingaddressid'],
        shippingAddressSnapshot: json['ShippingAddressSnapshot'] ?? json['shippingAddressSnapshot'] ?? json['shippingaddresssnapshot'],
        billingAddressSnapshot: json['BillingAddressSnapshot'] ?? json['billingAddressSnapshot'] ?? json['billingaddresssnapshot'],
        shippingAddress: _parseAddress(json['ShippingAddress'] ?? json['shippingAddress']),
        billingAddress: _parseAddress(json['BillingAddress'] ?? json['billingAddress']),
        paymentMethod: json['PaymentMethod'] ?? json['paymentMethod'] ?? json['paymentmethod'],
        paymentStatus: json['PaymentStatus'] ?? json['paymentStatus'] ?? json['paymentstatus'],
        paidAt: (json['PaidAt'] ?? json['paidAt']) != null ? DateTime.parse(json['PaidAt'] ?? json['paidAt']) : null,
        orderStatus: (json['OrderStatus'] ?? json['orderStatus'] ?? json['orderstatus'] ?? 'pending').toString(),
        shippingCompany: json['ShippingCompany'] ?? json['shippingCompany'] ?? json['shippingcompany'],
        trackingNumber: json['TrackingNumber'] ?? json['trackingNumber'] ?? json['trackingnumber'],
        shippedAt: (json['ShippedAt'] ?? json['shippedAt']) != null ? DateTime.parse(json['ShippedAt'] ?? json['shippedAt']) : null,
        deliveredAt: (json['DeliveredAt'] ?? json['deliveredAt']) != null ? DateTime.parse(json['DeliveredAt'] ?? json['deliveredAt']) : null,
        customerNote: json['CustomerNote'] ?? json['customerNote'] ?? json['customernote'],
        adminNote: json['AdminNote'] ?? json['adminNote'] ?? json['adminnote'],
        cancelledAt: (json['CancelledAt'] ?? json['cancelledAt']) != null ? DateTime.parse(json['CancelledAt'] ?? json['cancelledAt']) : null,
        cancelReason: json['CancelReason'] ?? json['cancelReason'] ?? json['cancelreason'],
        couponCode: json['CouponCode'] ?? json['couponCode'] ?? json['couponcode'],
        erpOrderId: json['ErpOrderId'] ?? json['erpOrderId'] ?? json['erporderid'],
        erpSyncStatus: json['ErpSyncStatus'] ?? json['erpSyncStatus'] ?? json['erpsyncstatus'],
        erpSyncedAt: (json['ErpSyncedAt'] ?? json['erpSyncedAt']) != null ? DateTime.parse(json['ErpSyncedAt'] ?? json['erpSyncedAt']) : null,
        // Faz 22: alanlar yoksa null kalır — eski API ile de açılabilsin.
        groupId: _nullableString(json['GroupId'] ?? json['groupId'] ?? json['group_id']),
        groupNumber: _nullableString(json['GroupNumber'] ?? json['groupNumber'] ?? json['group_number']),
        groupSeq: _parseIntOrNull(json['GroupSeq'] ?? json['groupSeq'] ?? json['group_seq']),
        erpSourceId: _nullableString(json['ErpSourceId'] ?? json['erpSourceId'] ?? json['erp_source_id']),
        erpSourceCode: _nullableString(json['ErpSourceCode'] ?? json['erpSourceCode'] ?? json['erp_source_code']),
        erpSourceName: _nullableString(json['ErpSourceName'] ?? json['erpSourceName'] ?? json['erp_source_name']),
        groupOrderCount: _parseIntOrNull(json['GroupOrderCount'] ?? json['groupOrderCount'] ?? json['group_order_count']),
        createdAt: (json['CreatedAt'] ?? json['createdAt']) != null 
            ? DateTime.parse(json['CreatedAt'] ?? json['createdAt']) 
            : DateTime.now(),
        updatedAt: (json['UpdatedAt'] ?? json['updatedAt']) != null
            ? DateTime.parse(json['UpdatedAt'] ?? json['updatedAt'])
            : DateTime.now(),
        // OrderModel.fromJson içinde bulun ve değiştirin:
        items: json['Items'] is List 
            ? (json['Items'] as List).map((item) {
                if (item is Map<String, dynamic>) {
                  return OrderItemModel.fromJson(item);
                } else {
                  // Eğer item bir Map değilse boş model dön veya logla
                  print('⚠️ Warning: Order item is not a map: $item');
                  return OrderItemModel(
                    orderItemId: '', orderId: '', productSnapshot: '{}', 
                    quantity: 0, unitPrice: 0, vatRate: '0', 
                    totalPrice: 0, totalVat: 0, createdAt: DateTime.now()
                  );
                }
              }).toList() 
    : [],
      );
    } catch (e) {
      print('❌ OrderModel parsing failed for: $json');
      print('❌ Error details: $e');
      rethrow;
    }
  }

  /// Boş dizeyi de null sayar: API bazı alanları boş string döndürebiliyor,
  /// ekranlarda "şirket yok" ile "şirket boş" aynı davranmalı.
  static String? _nullableString(dynamic value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  static int? _parseIntOrNull(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) return value.toInt();
    return int.tryParse(value.toString());
  }

  /// Siparişin görünen numarası. Faz 16'dan sonra `ORD-20260825-00001-1`
  /// biçiminde; numara boşsa (çok eski kayıt) kimliğe düşer.
  String get displayNumber => orderNumber.isNotEmpty ? orderNumber : orderId;

  /// Grup rozetinin gösterilmesi anlamlı mı — grup numarası var ve grupta
  /// birden çok sipariş var.
  bool get isPartOfMultiOrderGroup =>
      (groupNumber?.isNotEmpty ?? false) && (groupOrderCount ?? 1) > 1;

  static AddressModel? _parseAddress(dynamic value) {
    if (value == null) return null;
    if (value is Map<String, dynamic>) {
      return AddressModel.fromJson(value);
    }
    return null;
  }

  // Model'i JSON'a çevir
  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'userId': userId,
      'orderNumber': orderNumber,
      'subtotal': subtotal,
      'totalVat': totalVat,
      'shippingCost': shippingCost,
      'discountAmount': discountAmount,
      'totalAmount': totalAmount,
      'shippingAddressId': shippingAddressId,
      'billingAddressId': billingAddressId,
      'shippingAddressSnapshot': shippingAddressSnapshot,
      'billingAddressSnapshot': billingAddressSnapshot,
      'shippingAddress': shippingAddress?.toJson(),
      'billingAddress': billingAddress?.toJson(),
      'paymentMethod': paymentMethod,
      'paymentStatus': paymentStatus,
      'paidAt': paidAt?.toIso8601String(),
      'orderStatus': orderStatus,
      'shippingCompany': shippingCompany,
      'trackingNumber': trackingNumber,
      'shippedAt': shippedAt?.toIso8601String(),
      'deliveredAt': deliveredAt?.toIso8601String(),
      'customerNote': customerNote,
      'adminNote': adminNote,
      'cancelledAt': cancelledAt?.toIso8601String(),
      'cancelReason': cancelReason,
      'couponCode': couponCode,
      'erpOrderId': erpOrderId,
      'erpSyncStatus': erpSyncStatus,
      'erpSyncedAt': erpSyncedAt?.toIso8601String(),
      'groupId': groupId,
      'groupNumber': groupNumber,
      'groupSeq': groupSeq,
      'erpSourceId': erpSourceId,
      'erpSourceCode': erpSourceCode,
      'erpSourceName': erpSourceName,
      'groupOrderCount': groupOrderCount,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'items': items.map((item) => item.toJson()).toList(),
    };
  }

  // Double parse helper
  static double parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  // Boş model
  static OrderModel empty() {
    return OrderModel(
      orderId: '',
      userId: '',
      orderNumber: '',
      subtotal: 0.0,
      totalVat: 0.0,
      shippingCost: 0.0,
      discountAmount: 0.0,
      totalAmount: 0.0,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is OrderModel && 
        other.orderId == orderId && 
        other.orderStatus == orderStatus &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode => Object.hash(orderId, orderStatus, updatedAt);

  // CopyWith
  OrderModel copyWith({
    String? orderId,
    String? userId,
    String? orderNumber,
    double? subtotal,
    double? totalVat,
    double? shippingCost,
    double? discountAmount,
    double? totalAmount,
    String? shippingAddressId,
    String? billingAddressId,
    String? paymentMethod,
    String? paymentStatus,
    DateTime? paidAt,
    String? orderStatus,
    String? shippingCompany,
    String? trackingNumber,
    DateTime? shippedAt,
    DateTime? deliveredAt,
    String? customerNote,
    String? adminNote,
    List<OrderItemModel>? items,
    AddressModel? shippingAddress,  // ← EKLE
    AddressModel? billingAddress,   // ← EKLE
  }) {
    return OrderModel(
      orderId: orderId ?? this.orderId,
      userId: userId ?? this.userId,
      orderNumber: orderNumber ?? this.orderNumber,
      subtotal: subtotal ?? this.subtotal,
      totalVat: totalVat ?? this.totalVat,
      shippingCost: shippingCost ?? this.shippingCost,
      discountAmount: discountAmount ?? this.discountAmount,
      totalAmount: totalAmount ?? this.totalAmount,
      shippingAddressId: shippingAddressId ?? this.shippingAddressId,
      billingAddressId: billingAddressId ?? this.billingAddressId,
      shippingAddress: shippingAddress ?? this.shippingAddress,  // ← EKLE
      billingAddress: billingAddress ?? this.billingAddress,     // ← EKLE
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paidAt: paidAt ?? this.paidAt,
      orderStatus: orderStatus ?? this.orderStatus,
      shippingCompany: shippingCompany ?? this.shippingCompany,
      trackingNumber: trackingNumber ?? this.trackingNumber,
      shippedAt: shippedAt ?? this.shippedAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      customerNote: customerNote ?? this.customerNote,
      adminNote: adminNote ?? this.adminNote,
      // Faz 22: grup ve şirket alanları kopyada KORUNUR; yoksa durum
      // güncellemesinden sonra şirket rozeti ekrandan kayboluyor.
      erpOrderId: erpOrderId,
      erpSyncStatus: erpSyncStatus,
      erpSyncedAt: erpSyncedAt,
      groupId: groupId,
      groupNumber: groupNumber,
      groupSeq: groupSeq,
      erpSourceId: erpSourceId,
      erpSourceCode: erpSourceCode,
      erpSourceName: erpSourceName,
      groupOrderCount: groupOrderCount,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      items: items ?? this.items,
    );
  }
}

// Order Item Model
class OrderItemModel {
  final String orderItemId;
  final String orderId;
  final String? productId;
  final String productSnapshot;
  final int quantity;
  final double unitPrice;
  final String vatRate;
  final double totalPrice;
  final double totalVat;
  final String? erpProductId;
  final DateTime createdAt;

  OrderItemModel({
    required this.orderItemId,
    required this.orderId,
    this.productId,
    required this.productSnapshot,
    required this.quantity,
    required this.unitPrice,
    required this.vatRate,
    required this.totalPrice,
    required this.totalVat,
    this.erpProductId,
    required this.createdAt,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
      try {
        return OrderItemModel(
          orderItemId: (json['OrderItemId'] ?? json['orderItemId'] ?? '').toString(),
          orderId: (json['OrderId'] ?? json['orderId'] ?? '').toString(),
          productId: json['ProductId']?.toString() ?? json['productId']?.toString(),
          
          // ProductSnapshot kontrolü: Eğer Map ise string'e çevir, zaten String ise olduğu gibi al
          productSnapshot: json['ProductSnapshot'] is Map 
              ? jsonEncode(json['ProductSnapshot']) 
              : (json['ProductSnapshot']?.toString() ?? '{}'),

          // Quantity'yi güvenli parse et
          quantity: int.tryParse(json['Quantity']?.toString() ?? json['quantity']?.toString() ?? '0') ?? 0,
          
          unitPrice: OrderModel.parseDouble(json['UnitPrice'] ?? json['unitPrice']),
          
          // VatRate String bekliyor, garantileyelim
          vatRate: (json['VatRate'] ?? json['vatRate'] ?? '0').toString(),
          
          totalPrice: OrderModel.parseDouble(json['TotalPrice'] ?? json['totalPrice']),
          totalVat: OrderModel.parseDouble(json['TotalVat'] ?? json['totalVat']),
          erpProductId: json['ErpProductId']?.toString(),
          
          createdAt: (json['CreatedAt'] ?? json['createdAt']) != null
              ? DateTime.parse((json['CreatedAt'] ?? json['createdAt']).toString())
              : DateTime.now(),
        );
      } catch (e) {
        print('❌ OrderItemModel parsing crash: $e');
        print('❌ Problematic JSON part: $json');
        rethrow;
      }
    }

  Map<String, dynamic> toJson() {
    return {
      'orderItemId': orderItemId,
      'orderId': orderId,
      'productId': productId,
      'productSnapshot': productSnapshot,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'vatRate': vatRate,
      'totalPrice': totalPrice,
      'totalVat': totalVat,
      'erpProductId': erpProductId,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}