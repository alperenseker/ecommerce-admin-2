import 'package:flutter/cupertino.dart';

import '../../../utils/constants/enums.dart';

class MessageModel {
  String id;
  String senderId;
  String content;
  DateTime timestamp;
  ChatMessageStatus status;
  MessageType type;
  String? mediaUrl; // URL for voice/image media
  String? replyToMessageId; // If this is a reply
  String? replyToMessageContent; // Content of the message being replied to
  MessageType? replyToMessageType; // Type of the message being replied to
  int? size; // Size of the audio file in bytes
  Duration? audioDuration; // Duration of the audio file
  List<double>? audioWaveData; // Audio wave data for visualization

  MessageModel({
    required this.id,
    required this.senderId,
    required this.content,
    required this.timestamp,
    required this.status,
    required this.type,
    this.mediaUrl,
    this.replyToMessageId,
    this.replyToMessageContent,
    this.replyToMessageType,
    this.size,
    this.audioDuration,
    this.audioWaveData,
  });


  static final MessageModel empty = MessageModel(id: '', senderId: '', content: '', timestamp: DateTime(1970, 1, 1),status: ChatMessageStatus.failed,type: MessageType.text,);

  // MessageModel'e ekle
  factory MessageModel.fromJson(Map<String, dynamic> data) {
    try {
      return MessageModel(
        // id ve messageId (Npgsql bazen farklı isimlendirebilir) kontrolü
        id: (data['MessageId'] ?? data['messageId'] ?? data['Id'] ?? data['id'] ?? '').toString(),
        senderId: (data['SenderId'] ?? data['senderId'] ?? '').toString(),
        content: data['Content'] ?? data['content'] ?? '',
        timestamp: (data['Timestamp'] ?? data['timestamp']) != null
            ? DateTime.parse(data['Timestamp'] ?? data['timestamp']).toLocal()
            : DateTime.now(),
        status: messageStatusFromString(data['Status'] ?? data['status'] ?? ''),
        type: messageTypeFromString(data['Type'] ?? data['type'] ?? 'text'),
        mediaUrl: data['MediaUrl'] ?? data['mediaUrl'],
        replyToMessageId: data['ReplyToMessageId'] ?? data['replyToMessageId'],
        replyToMessageContent: data['ReplyToMessageContent'] ?? data['replyToMessageContent'],
        replyToMessageType: (data['ReplyToMessageType'] ?? data['replyToMessageType']) != null
            ? messageTypeFromString(data['ReplyToMessageType'] ?? data['replyToMessageType'])
            : null,
        size: data['Size'] ?? data['size'],
        audioDuration: (data['AudioDuration'] ?? data['audioDuration']) != null
            ? Duration(milliseconds: data['AudioDuration'] ?? data['audioDuration'])
            : null,
        audioWaveData: (data['AudioWaveData'] ?? data['audioWaveData']) != null
            ? List<double>.from(data['AudioWaveData'] ?? data['audioWaveData'])
            : null,
      );
    } catch (e) {
      debugPrint("MessageModel Error fromJson: $e");
      // Hata durumunda boş bir model dönmek uygulamanın çökmesini engeller
      return MessageModel.empty; 
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'content': content,
      'timestamp': timestamp.toUtc().toIso8601String(), // ← düzelt
      'status': status.name,
      'type': type.name,
      'mediaUrl': mediaUrl,
      'replyToMessageId': replyToMessageId,
      'replyToMessageContent': replyToMessageContent,
      'replyToMessageType': replyToMessageType?.name,
      'size': size,
      'audioDuration': audioDuration?.inMilliseconds,
      'audioWaveData': audioWaveData,
    };
  }

  // Helper function to convert string to MessageStatus
  static ChatMessageStatus messageStatusFromString(String status) {
    switch (status) {
      case 'read':
        return ChatMessageStatus.read;
      case 'delivered':
        return ChatMessageStatus.delivered;
      case 'sent':
        return ChatMessageStatus.sent;
      case 'failed':
        return ChatMessageStatus.failed;
      case 'sending':
        return ChatMessageStatus.sending;
      default:
        return ChatMessageStatus.failed;
    }
  }

  // Helper function to convert string to MessageType
  static MessageType messageTypeFromString(String type) {
    switch (type) {
      case 'text':
        return MessageType.text;
      case 'audio':
        return MessageType.audio;
      case 'image':
        return MessageType.image;
      default:
        return MessageType.text;
    }
  }
}
