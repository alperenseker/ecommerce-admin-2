import 'package:t_utils/t_utils.dart';

class ReviewModel {
  final String reviewId;
  final String productId;
  final String userId;
  final int rating;
  final String? title;
  final String? body;
  final List<String> images;
  String status; // mutable — statusToggleSwitch için
  final bool isVerifiedPurchase;
  final int helpfulCount;
  final int notHelpfulCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Kullanıcı bilgileri (JOIN ile gelen)
  final String? userName;
  final String? userSurname;
  final String? userProfileImage;
  final String? userUsername;

  // Ürün bilgileri (JOIN ile gelen — eski modelden geliyor)
  final String productName;
  final String productImage;

  /// **Yorumun şirketi = ürünün şirketi** (Faz 21/23). Kod taşır
  /// (`fores`, `foral`); moderasyon listesi bunu superAdmin'e kolon olarak
  /// gösteriyor. Kapsam sunucuda uygulanıyor — bu alan yalnız gösterim.
  final String erpSource;

  ReviewModel({
    required this.reviewId,
    required this.productId,
    required this.userId,
    required this.rating,
    this.title,
    this.body,
    this.images = const [],
    this.status = 'pending',
    this.isVerifiedPurchase = false,
    this.helpfulCount = 0,
    this.notHelpfulCount = 0,
    required this.createdAt,
    required this.updatedAt,
    this.userName,
    this.userSurname,
    this.userProfileImage,
    this.userUsername,
    this.productName = '',
    this.productImage = '',
    this.erpSource = '',
  });

  // ─── Backward-compatible getters (controller & table için) ──────────────────

  /// Eski modelde `id` → yeni modelde `reviewId`
  String get id => reviewId;

  /// Eski modelde `reviewText` → yeni modelde `body`
  String get reviewText => body ?? '';

  /// Eski modelde `rating` double → yeni modelde int, double getter eklendi
  double get ratingDouble => rating.toDouble();

  /// Eski modelde `isApproved` bool → `status == 'approved'`'dan türetildi
  bool get isApproved => status == 'approved';

  /// isApproved setter → status alanını günceller (statusToggleSwitch için)
  set isApproved(bool value) => status = value ? 'approved' : 'rejected';

  /// Eski modelde `userName` non-null → null-safe getter
  String get userNameSafe => userName ?? userUsername ?? '';

  /// formattedDate — TFormatter kullanır (eski modelle aynı)
  String get formattedDate => TFormatter.formatDate(createdAt);

  String get formattedUpdatedAtDate => TFormatter.formatDate(updatedAt);

  /// displayName — kullanıcı adı birleştirme
  String get displayName {
    if (userUsername != null && userUsername!.isNotEmpty) return userUsername!;
    final parts = [userName, userSurname].whereType<String>().join(' ');
    return parts.isNotEmpty ? parts : 'Anonymous';
  }

  // ─── JSON ───────────────────────────────────────────────────────────────────

  factory ReviewModel.fromJson(Map<String, dynamic> json) {
    // Backend PascalCase ('ReviewId') veya camelCase ('reviewId') her ikisini de destekler
    dynamic v(String pascal, String camel) => json[pascal] ?? json[camel];

    return ReviewModel(
      reviewId:           v('ReviewId',           'reviewId')           as String?  ?? '',
      productId:          v('ProductId',          'productId')          as String?  ?? '',
      userId:             v('UserId',             'userId')             as String?  ?? '',
      rating:             ((v('Rating',           'rating'))            as num?)?.toInt() ?? 0,
      title:              v('Title',              'title')              as String?,
      body:               v('Body',               'body')               as String?,
      images:             (v('Images',            'images')             as List<dynamic>?)
                              ?.map((e) => e as String).toList() ?? [],
      status:             v('Status',             'status')             as String?  ?? 'pending',
      isVerifiedPurchase: v('IsVerifiedPurchase', 'isVerifiedPurchase') as bool?    ?? false,
      helpfulCount:       ((v('HelpfulCount',     'helpfulCount'))      as num?)?.toInt() ?? 0,
      notHelpfulCount:    ((v('NotHelpfulCount',  'notHelpfulCount'))   as num?)?.toInt() ?? 0,
      createdAt:          v('CreatedAt', 'createdAt') != null
                              ? DateTime.parse(v('CreatedAt', 'createdAt') as String)
                              : DateTime.now(),
      updatedAt:          v('UpdatedAt', 'updatedAt') != null
                              ? DateTime.parse(v('UpdatedAt', 'updatedAt') as String)
                              : DateTime.now(),
      userName:           v('UserName',           'userName')           as String?,
      userSurname:        v('UserSurname',        'userSurname')        as String?,
      userProfileImage:   v('UserProfileImage',   'userProfileImage')   as String?,
      userUsername:       v('UserUsername',       'userUsername')       as String?,
      productName:        v('ProductName',        'productName')        as String?  ?? '',
      productImage:       v('ProductImage',       'productImage')       as String?  ?? '',
      erpSource:          v('ErpSource',          'erpSource')          as String?  ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'reviewId':           reviewId,
    'productId':          productId,
    'userId':             userId,
    'rating':             rating,
    'title':              title,
    'body':               body,
    'images':             images,
    'status':             status,
    'isVerifiedPurchase': isVerifiedPurchase,
    'helpfulCount':       helpfulCount,
    'notHelpfulCount':    notHelpfulCount,
    'createdAt':          createdAt.toIso8601String(),
    'updatedAt':          updatedAt.toIso8601String(),
    'userName':           userName,
    'userSurname':        userSurname,
    'userProfileImage':   userProfileImage,
    'userUsername':       userUsername,
    'productName':        productName,
    'productImage':       productImage,
    'erpSource':          erpSource,
  };

  ReviewModel copyWith({
    String?       reviewId,
    String?       productId,
    String?       userId,
    int?          rating,
    String?       title,
    String?       body,
    List<String>? images,
    String?       status,
    bool?         isVerifiedPurchase,
    int?          helpfulCount,
    int?          notHelpfulCount,
    DateTime?     createdAt,
    DateTime?     updatedAt,
    String?       userName,
    String?       userSurname,
    String?       userProfileImage,
    String?       userUsername,
    String?       erpSource,
    String?       productName,
    String?       productImage,
  }) =>
      ReviewModel(
        reviewId:           reviewId           ?? this.reviewId,
        productId:          productId          ?? this.productId,
        userId:             userId             ?? this.userId,
        rating:             rating             ?? this.rating,
        title:              title              ?? this.title,
        body:               body               ?? this.body,
        images:             images             ?? this.images,
        status:             status             ?? this.status,
        isVerifiedPurchase: isVerifiedPurchase ?? this.isVerifiedPurchase,
        helpfulCount:       helpfulCount       ?? this.helpfulCount,
        notHelpfulCount:    notHelpfulCount    ?? this.notHelpfulCount,
        createdAt:          createdAt          ?? this.createdAt,
        updatedAt:          updatedAt          ?? this.updatedAt,
        userName:           userName           ?? this.userName,
        userSurname:        userSurname        ?? this.userSurname,
        userProfileImage:   userProfileImage   ?? this.userProfileImage,
        userUsername:       userUsername       ?? this.userUsername,
        erpSource:          erpSource          ?? this.erpSource,
        productName:        productName        ?? this.productName,
        productImage:       productImage       ?? this.productImage,
      );

  static ReviewModel empty() => ReviewModel(
    reviewId:  '',
    productId: '',
    userId:    '',
    rating:    0,
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
  );
}

class ReviewSummaryModel {
  final double averageRating;
  final int totalReviews;
  final Map<int, int> ratingDistribution;

  const ReviewSummaryModel({
    this.averageRating = 0,
    this.totalReviews  = 0,
    this.ratingDistribution = const {1: 0, 2: 0, 3: 0, 4: 0, 5: 0},
  });

  factory ReviewSummaryModel.fromJson(Map<String, dynamic> json) {
    final dist = <int, int>{1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
    final raw   = json['ratingDistribution'] as Map<String, dynamic>?;
    raw?.forEach((k, v) => dist[int.tryParse(k) ?? 0] = (v as num?)?.toInt() ?? 0);

    return ReviewSummaryModel(
      averageRating:     (json['averageRating'] as num?)?.toDouble() ?? 0,
      totalReviews:       json['totalReviews']  as int? ?? 0,
      ratingDistribution: dist,
    );
  }

  double ratingPercent(int star) {
    if (totalReviews == 0) return 0;
    return (ratingDistribution[star] ?? 0) / totalReviews;
  }
}