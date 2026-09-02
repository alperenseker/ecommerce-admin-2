import '../../../features/chat/models/chat_model.dart';
import '../../../features/chat/models/message_model.dart';
import '../../../utils/constants/enums.dart';

abstract class ChatRepository {

  Future<void> connectSignalR(String userId);
  // Fetch all chats where the current user is a participant
  Future<List<ChatModel>> fetchUserChats(String currentUserId);

  // Fetch all messages for a specific chat, ordered by timestamp
  Future<List<MessageModel>> fetchMessages(String chatId);

  // Fetch messages with real-time updates for current Chat
  Stream<List<MessageModel>> listenToMessages(String chatId);

  // Listen to all chat changes for all chats
  Stream<List<ChatModel>> listenToAllChats(ChatType chatType);

  // Update the status of messages to 'seen'
  Future<void> markMessagesAsSeen(String chatId, String currentUserId);

  // Create a new chat between participants if not exists
  Future<ChatModel?> createChat(ChatModel chat);

  // Send a new message to a specific chat
  Future<String> sendMessage(String chatId, MessageModel message);

  // Utility methods for fetching chats by type or id
  Future<List<ChatModel>> getChatsByType(String currentUserId, ChatType chatType);
  Future<List<ChatModel>> getChatsByTypeOnly(ChatType chatType);
  Future<ChatModel> getChatById(String chatId);

  // Mark chat as read or seen
  Future<void> markChatAsRead(String chatId);
}

