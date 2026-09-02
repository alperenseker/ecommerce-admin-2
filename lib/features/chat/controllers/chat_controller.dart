import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:t_utils/utils/popups/loaders.dart';

import '../../../data/repositories/authentication/authentication_repository.dart';
import '../../../data/repositories/chat/api_chat_repository.dart';
import '../../../data/repositories/chat/chat_repository.dart';
import '../../../utils/exports.dart';
import '../../personalization/controllers/user_controller.dart';
import '../models/chat_model.dart';
import '../models/message_model.dart';
import '../models/participant_model.dart';

class ChatController extends GetxController {
  static ChatController get instance => Get.find();
  final ChatRepository _chatRepository = Get.find<ChatRepository>();

  // Observables
  var chats = <ChatModel>[].obs;
  var messages = <MessageModel>[].obs;
  var isEditing = false.obs;
  var isLoading = false.obs;
  var isSendingAttachment = false.obs;
  var currentChatId = ''.obs;
  var currentChat = ChatModel.empty().obs;
  var selectedChat = Rxn<ChatModel>();

  // Fix 2: Aktif stream subscription'ı tut — yeni chat seçilince eskisini iptal et
  StreamSubscription<List<MessageModel>>? _messageSubscription;

  @override
  void onInit() {
    super.onInit();
    // Fix 4: SignalR bağlantısını kur
    _initAsync();
  }

  Future<void> _initAsync() async {
    await _connectSignalR(); // önce bağlan
    await fetchUserChats();  // sonra chat'leri yükle
  }

  // Fix 4: SignalR bağlantısı
  Future<void> _connectSignalR() async {
    final userId = UserController.instance.user.value.id;
    if (userId.isEmpty) return;
    final repo = _chatRepository;
    if (repo is ApiChatRepository) {
      await repo.connectSignalR(userId);
    }
  }

  Future<void> fetchUserChats() async {
    try {
      chats.clear();
      currentChatId.value = '';
      isLoading.value = true;
      currentChat.value = ChatModel.empty();
      final userChats = await _chatRepository.getChatsByTypeOnly(ChatType.support);
      chats.assignAll(userChats);
    } finally {
      isLoading.value = false;
    }
  }

  void listenToAllChats() {
    _chatRepository.listenToAllChats(ChatType.support).listen((updatedChats) {
      chats.assignAll(updatedChats);
    });
  }

  Future<void> fetchMessages() async {
    try {
      if (currentChat.value.id.isEmpty) {
        final chat = await _chatRepository.getChatById(currentChatId.value);
        currentChat.value = chat;
      }
      isLoading.value = true;

      // Fix 2: Önceki subscription'ı iptal et
      await _messageSubscription?.cancel();
      _messageSubscription = null;

      // Fix 1: Stream'den gelen veri tüm liste mi tek mesaj mı ayırt et
      // listenToMessages ilk emit'te tüm listeyi gönderir (length > 1 olabilir)
      // Sonraki emit'lerde SignalR'dan tek mesaj gelir (length == 1)
      bool isFirstEmit = true;

      _messageSubscription = _chatRepository
          .listenToMessages(currentChatId.value)
          .listen((newMessages) {
        if (newMessages.isEmpty) return;

        if (isFirstEmit) {
          // İlk emit: tüm geçmiş mesajlar — replace et
          messages.assignAll(newMessages);
          isFirstEmit = false;
        } else {
          // Sonraki emit'ler: SignalR'dan gelen tek yeni mesaj — append et
          final incoming = newMessages.first;
          // Aynı id varsa ekleme (duplicate guard)
          final alreadyExists = messages.any((m) => m.id == incoming.id);
          if (!alreadyExists) {
            messages.add(incoming);
          }
        }

        markMessagesAsSeen();
        _updateChatLastMessageInList(newMessages.last);
      });
    } catch (e) {
      TLoaders.errorSnackBar(
          title: TTexts.ohSnap.tr, message: TTexts.unexpectedError.tr);
    } finally {
      isLoading.value = false;
    }
  }

  void _updateChatLastMessageInList(MessageModel message) {
    final chatIndex =
        chats.indexWhere((c) => c.id == currentChat.value.id);
    if (chatIndex == -1) return;

    final updated = chats[chatIndex];
    updated.lastMessage = message.content;
    updated.lastMessageType = message.type;
    updated.lastMessageTime = message.timestamp;
    updated.lastMessageStatus = message.status;
    updated.lastMessageSenderId = message.senderId;
    chats[chatIndex] = updated;
  }

  void markMessagesAsSeen() async {
    final currentUserId = UserController.instance.user.value.id;
    if (currentUserId.isEmpty || currentChatId.value.isEmpty) return;
    await _chatRepository.markMessagesAsSeen(currentChatId.value, currentUserId);
  }

  Future<void> createChat(
      {required ParticipantModel receiver, required ChatType chatType}) async {
    try {
      isLoading.value = true;
      final participants = [
        ParticipantModel(
          userId: UserController.instance.user.value.id,
          name: UserController.instance.user.value.fullName,
          profileImageURL: UserController.instance.user.value.profilePicture,
        ),
        receiver,
      ];

      final chat = ChatModel(
        id: '',
        participants: participants,
        lastMessageTime: DateTime.now(),
        chatType: chatType,
        participantIds: participants.map((p) => p.userId).toList(),
        referenceId: '',
      );

      final receivedChat = await _chatRepository.createChat(chat);
      if (receivedChat != null) {
        currentChat.value = receivedChat;
        final exists = chats.any((c) => c.id == receivedChat.id);
        if (!exists) chats.add(receivedChat);
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchChatsByType(
      String currentUserId, ChatType chatType) async {
    try {
      isLoading.value = true;
      final typedChats =
          await _chatRepository.getChatsByType(currentUserId, chatType);
      chats.assignAll(typedChats);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchChatsByTypeOnly(ChatType chatType) async {
    try {
      isLoading.value = true;
      final typedChats = await _chatRepository.getChatsByTypeOnly(chatType);
      chats.assignAll(typedChats);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> markChatAsRead(String chatId) async {
    await _chatRepository.markChatAsRead(chatId);
  }

  Future<void> sendTextMessage(String content) async {
    await _sendMessage(content, MessageType.text);
  }

  Future<void> sendImageMessage(File imagePath) async {
    TLoaders.warningSnackBar(
      title: TTexts.ohSnap.tr,
      message: 'Image upload is not supported yet.',
    );
  }

  Future<void> sendWebImageMessage() async {
    TLoaders.warningSnackBar(
      title: TTexts.ohSnap.tr,
      message: 'Image upload is not supported yet.',
    );
  }

  Future<void> _sendMessage(String content, MessageType messageType) async {
    final newMessage = MessageModel(
      id: '',
      senderId: Get.find<AuthenticationRepository>().authUser!.id,
      content: content,
      timestamp: DateTime.now(),
      status: ChatMessageStatus.sent,
      type: messageType,
    );

    // Fix 3: Optimistic UI — mesajı hemen göster
    //messages.insert(0, newMessage);
    //messages.add(newMessage);
    //updateChatLastMessage(newMessage);
    isEditing.value = false;

    try {
      final messageId =
          await _chatRepository.sendMessage(currentChat.value.id, newMessage);

      if (messageId.isNotEmpty) {
        // Geçici mesajı gerçek id ile güncelle
        final idx = messages.indexWhere((m) => m.id == newMessage.id);
        if (idx != -1) {
          messages[idx] = MessageModel(
            id: messageId,
            senderId: newMessage.senderId,
            content: newMessage.content,
            timestamp: newMessage.timestamp,
            status: ChatMessageStatus.sent,
            type: newMessage.type,
          );
        }
      }
    } catch (e) {
      // Başarısız mesajı failed yap
      final idx = messages.indexWhere((m) => m.id == newMessage.id);
      if (idx != -1) messages[idx].status = ChatMessageStatus.failed;
      debugPrint('sendMessage error type: ${e.runtimeType}');
      debugPrint('sendMessage error detail: $e');
/*       TLoaders.warningSnackBar(
          title: TTexts.ohSnap.tr,
          message: TTexts.failedToSendMessagePleaseTryAgain.tr); */
    }
  }

  void updateChatLastMessage(MessageModel message) {
    currentChat.value.lastMessage = message.content;
    currentChat.value.lastMessageType = message.type;
    currentChat.value.lastMessageStatus = message.status;
    currentChat.value.lastMessageTime = message.timestamp;
    currentChat.value.lastMessageSenderId = message.senderId;
  }

  void selectChat(ChatModel chat) {
    selectedChat.value = chat;
  }

  @override
  void onClose() {
    _messageSubscription?.cancel();
    super.onClose();
  }
}