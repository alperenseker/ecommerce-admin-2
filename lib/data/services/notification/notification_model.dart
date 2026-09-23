import 'package:t_utils/t_utils.dart';


class NotificationModel {
  String id; // Unique ID for the notification
  final String title; // Notification title
  final String body; // Notification body
  final String senderId; // ID of the sender (e.g., system, admin, or user)
  final List<String> recipientIds; // List of IDs of recipients (can be one or multiple)
  final String type; // Notification type (e.g., order, message, promotion, etc.)
  final DateTime createdAt; // Timestamp when notification was created
  final DateTime? seenAt; // Timestamp when the notification was seen (optional)
  final Map<String, bool> seenBy; // Tracks who has seen it {userId: true/false}
  final String route; // Route for deep linking in the app
  final String routeId; // Route for deep linking in the app
  final bool isBroadcast; // If it's sent to multiple recipients (true if broadcast)

  NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.senderId,
    required this.recipientIds,
    required this.type,
    required this.createdAt,
    this.seenAt,
    required this.seenBy,
    required this.route,
    required this.routeId,
    required this.isBroadcast,
  });

  String get formattedDate => TFormatter.formatDateAndTime(createdAt);
  String get formattedSentDate => TFormatter.formatDateAndTime(seenAt);

  factory NotificationModel.fromJson(String id, Map<String, dynamic> map) {
    return NotificationModel(
      id: id,
      title: map.containsKey('title') ? map['title'] ?? '' : '',
      body: map.containsKey('body') ? map['body'] ?? '' : '',
      senderId: map.containsKey('senderId') ? map['senderId'] ?? '' : '',
      recipientIds: map.containsKey('recipientIds') ? List<String>.from(map['recipientIds'] ?? []) : [],
      type: map.containsKey('type') ? map['type'] ?? '' : '',
      // default to current time if null
      createdAt: _parseDate(map['createdAt']) ?? DateTime.now(),
      seenAt: _parseDate(map['seenAt']),
      seenBy: map.containsKey('seenBy') ? Map<String, bool>.from(map['seenBy'] ?? {}) : {},
      route: map.containsKey('route') ? map['route'] ?? '' : '',
      routeId: map.containsKey('routeId') ? map['routeId'] ?? '' : '',
      isBroadcast: map.containsKey('isBroadcast') ? map['isBroadcast'] ?? false : false,
    );
  }

  /// API tarihleri ISO8601 String olarak döner. Eskiden Firestore Timestamp
  /// için `.toDate()` çağrılıyordu; String'de bu metot yok ve liste parse
  /// edilirken tüm istek "Something went wrong" ile düşüyordu.
  static DateTime? _parseDate(dynamic value) {
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  static NotificationModel empty() => NotificationModel(
      id: '',
      createdAt: DateTime.now(),
      title: '',
      type: '',
      body: '',
      isBroadcast: true,
      recipientIds: [],
      route: '',
      routeId: '',
      seenBy: {},
      senderId: '');

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'senderId': senderId,
      'recipientIds': recipientIds,
      'type': type,
      'createdAt': createdAt,
      'seenAt': seenAt,
      'seenBy': seenBy,
      'route': route,
      'routeId': routeId,
      'isBroadcast': isBroadcast,
    };
  }
}
