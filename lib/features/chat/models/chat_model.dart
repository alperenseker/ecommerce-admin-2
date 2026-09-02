import '../../../utils/constants/enums.dart';
import 'message_model.dart';
import 'participant_model.dart';

class ChatModel {
  String id;
  List<ParticipantModel> participants; // List of ParticipantModel instances
  String lastMessage;
  MessageType lastMessageType;
  DateTime lastMessageTime;
  ChatMessageStatus lastMessageStatus;
  bool isGroupChat;
  String lastMessageSenderId;
  ChatType chatType;
  List<String> participantIds; // List of participant userIds for querying
  String referenceId;

  ChatModel({
    required this.id,
    required this.participants,
    required this.participantIds, // New field
    this.lastMessageType = MessageType.text,
    this.lastMessage = '',
    this.lastMessageStatus = ChatMessageStatus.failed,
    required this.lastMessageTime,
    this.isGroupChat = false,
    this.lastMessageSenderId = '',
    required this.chatType,
    required this.referenceId,
  });

  factory ChatModel.empty() =>
      ChatModel(id: '', participants: [], participantIds: [], lastMessageTime: DateTime.now(), chatType: ChatType.support, referenceId: '');

  factory ChatModel.fromJson(Map<String, dynamic> data) {
    return ChatModel(
      id: (data['Id'] ?? data['id'] ?? '').toString(),
      participants: data.containsKey('Participants') || data.containsKey('participants')
          ? ((data['Participants'] ?? data['participants']) as List)
              .map((p) => ParticipantModel.fromJson(p))
              .toList()
          : [],
      participantIds: List<String>.from(data['ParticipantIds'] ?? data['participantIds'] ?? []),
      lastMessage: data['LastMessage'] ?? data['lastMessage'] ?? '',
      lastMessageType: (data.containsKey('LastMessageType') || data.containsKey('lastMessageType'))
          ? MessageModel.messageTypeFromString(data['LastMessageType'] ?? data['lastMessageType'])
          : MessageType.text,
      lastMessageTime: (data['LastMessageTime'] ?? data['lastMessageTime']) != null
          ? DateTime.parse(data['LastMessageTime'] ?? data['lastMessageTime']).toLocal()
          : DateTime.now(),
      lastMessageStatus: (data.containsKey('LastMessageStatus') || data.containsKey('lastMessageStatus'))
          ? messageStatusFromString(data['LastMessageStatus'] ?? data['lastMessageStatus'])
          : ChatMessageStatus.failed,
      isGroupChat: data['IsGroupChat'] ?? data['isGroupChat'] ?? false,
      lastMessageSenderId: data['LastMessageSenderId'] ?? data['lastMessageSenderId'] ?? '',
      chatType: (data.containsKey('ChatType') || data.containsKey('chatType'))
          ? chatTypeFromString(data['ChatType'] ?? data['chatType'])
          : ChatType.support,
      referenceId: data['ReferenceId'] ?? data['referenceId'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'participants': participants.map((p) => p.toJson()).toList(),
      'participantIds': participantIds,
      'lastMessage': lastMessage,
      'lastMessageType': lastMessageType.name,
      'lastMessageTime': lastMessageTime.toUtc().toIso8601String(),
      'lastMessageStatus': lastMessageStatus.name,
      'isGroupChat': isGroupChat,
      'lastMessageSenderId': lastMessageSenderId,
      'chatType': chatType.name,
      'referenceId': referenceId,
    };
  }

}

ChatMessageStatus messageStatusFromString(String messageStatus) {
  switch (messageStatus) {
    case 'read':
      return ChatMessageStatus.read;
    case 'delivered':
      return ChatMessageStatus.delivered;
    case 'sent':
      return ChatMessageStatus.sent;
    case 'failed':
      return ChatMessageStatus.failed;
    default:
      return ChatMessageStatus.failed;
  }
}

ChatType chatTypeFromString(String chatType) {
  switch (chatType) {
    default:
      return ChatType.support; // Default
  }
}
