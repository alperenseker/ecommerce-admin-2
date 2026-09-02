import 'dart:async';
import 'package:cwt_ecommerce_admin_panel/data/abstract/api_base_repository.dart';
import 'package:cwt_ecommerce_admin_panel/data/repositories/chat/chat_repository.dart';
import 'package:cwt_ecommerce_admin_panel/features/personalization/controllers/user_controller.dart';
import 'package:cwt_ecommerce_admin_panel/features/product_management/controllers/order/order_controller.dart';
import 'package:cwt_ecommerce_admin_panel/features/product_management/controllers/review/review_controller.dart';
import 'package:get/get.dart';
import 'package:signalr_netcore/signalr_client.dart';
import '../../../features/chat/models/chat_model.dart';
import '../../../features/chat/models/message_model.dart';
import '../../../utils/constants/enums.dart';

class ApiChatRepository extends TApiRepositoryController<ChatModel>
    implements ChatRepository {
  static ApiChatRepository get instance => Get.find();

  HubConnection? _hubConnection;

  final Map<String, StreamController<List<MessageModel>>> _messageControllers = {};
  final Map<String, StreamController<List<ChatModel>>> _chatControllers = {};

  String? _activeChatId;

  // Fix 3: Gönderen kişinin kendi mesajını tekrar almaması için
  String? _lastSentMessageId;

  ApiChatRepository()
      : super(
          fromJson: (json) => ChatModel.fromJson(json),
          toJson: (chat) => chat.toJson(),
          getId: (chat) => chat.id,
        );

  @override
  String getEndpoint() => 'chat';

  // ─── SignalR ──────────────────────────────────────────────────────────────
  //
  // **Kapsam gözden geçirildi (Faz 23).** Panel hub'da yalnız iki gruba
  // katılıyor ve ikisi de sunucuda daraltılmış durumda:
  //
  // - `JoinUserChannel(userId)` → **kişisel** kanal. `ChatUpdated`,
  //   `NewOrderCreated` ve `NewReviewCreated` olaylarını API yalnız ilgili
  //   şirkete atanmış adminlere + superAdmin'lere gönderiyor (Faz 18/21).
  //   Yani kapsam dışı bir olay bu kanala hiç düşmüyor.
  // - `JoinChat(chatId)` → yalnız panelde **açılan** sohbet için çağrılıyor;
  //   sohbeti açmak REST'ten geçiyor ve kapsam dışı `chatId` orada 404
  //   dönüyor (`CanAccessChatAsync`, Faz 21).
  //
  // Bu yüzden panelde ek bir eleme yapılmıyor: yapılsaydı güvenlik yine
  // sunucudan gelirdi, buradaki kod yalnız gösterimi bozardı.
  //
  // ⚠️ Açık kalan (Faz 21 notu, panelin işi değil): `ChatHub` kimlik
  // doğrulamıyor — üç istemci de jetonsuz bağlanıyor. Hub'ın kapatılması
  // web+mobil+panel değişikliği gerektiriyor, ayrı iş.
  @override
  Future<void> connectSignalR(String userId) async {
    if (_hubConnection != null &&
        _hubConnection!.state == HubConnectionState.Connected) return;

    final hubUrl = '${dio.options.baseUrl.replaceAll('/api', '')}chathub';

    _hubConnection = HubConnectionBuilder()
        .withUrl(hubUrl)
        .withAutomaticReconnect()
        .build();

    _hubConnection!.on('ReceiveMessage', (args) {
      if (args == null || args.isEmpty) return;
      final msg = MessageModel.fromJson(args[0] as Map<String, dynamic>);

      print('Received message via SignalR: ${msg.id} from ${msg.senderId}');

      // Fix 3: Kendi gönderdiğimiz mesajı tekrar ekleme
      if (msg.id == _lastSentMessageId) return;

      final controller = _messageControllers[_activeChatId];
      if (controller != null && !controller.isClosed) {
        controller.add([msg]); // Tek mesaj — controller tarafı append eder
      }
    });

    _hubConnection!.on('ChatUpdated', (args) {
      if (args == null || args.isEmpty) return;
      final chat = ChatModel.fromJson(args[0] as Map<String, dynamic>);
      for (final controller in _chatControllers.values) {
        if (!controller.isClosed) controller.add([chat]);
      }
    });

    _hubConnection!.on('NewOrderCreated', (args) {
      if (args == null || args.isEmpty) return;
      
      try {
        print('Received NewOrderCreated notification via SignalR: ${args[0]}');
        final controller = Get.find<OrderController>();
        controller.refreshData();
      } catch (e) {
        print('OrderController not found: $e');
      }
    });

    _hubConnection!.on('NewReviewCreated', (args) {
      if (args == null || args.isEmpty) return;
      
      try {
        print('Received NewReviewCreated notification via SignalR: ${args[0]}');

        if (!Get.isRegistered<ReviewController>()) return;
        final controller = Get.find<ReviewController>();
        controller.refreshData();
      } catch (e) {
        print('ReviewController not found: $e');
      }
    });

    await _hubConnection!.start();
    await _hubConnection!.invoke('JoinUserChannel', args: [userId]);
  }

  Future<void> joinChat(String chatId) async {
    _activeChatId = chatId;
    await _hubConnection?.invoke('JoinChat', args: [chatId]);
  }

  Future<void> leaveChat(String chatId) async {
    await _hubConnection?.invoke('LeaveChat', args: [chatId]);
    _messageControllers[chatId]?.close();
    _messageControllers.remove(chatId);
    if (_activeChatId == chatId) _activeChatId = null;
  }

  Future<void> sendTyping(String chatId, String userId, bool isTyping) async {
    await _hubConnection?.invoke('Typing', args: [chatId, userId, isTyping]);
  }

  // ─── listenToMessages ─────────────────────────────────────────────────────

  @override
  Stream<List<MessageModel>> listenToMessages(String chatId) {
    // Fix 2: Eski controller'ı kapat, yenisini aç
    _messageControllers[chatId]?.close();
    _messageControllers.remove(chatId);

    final controller = StreamController<List<MessageModel>>.broadcast();
    _messageControllers[chatId] = controller;

    joinChat(chatId).then((_) async {
      // İlk yüklemede tüm listeyi gönder
      final messages = await fetchMessages(chatId);
      if (!controller.isClosed) controller.add(messages);
    });

    // Fix 1: Stream'den gelen veri tüm liste mi tek mesaj mı belli
    // Tüm liste: ilk yükleme (fetchMessages'dan)
    // Tek mesaj [msg]: SignalR'dan gelen yeni mesaj
    // Controller (ChatController) bu ayrımı length'e göre yapacak
    return controller.stream;
  }

  // ─── listenToAllChats ─────────────────────────────────────────────────────

  @override
  Stream<List<ChatModel>> listenToAllChats(ChatType chatType) {
    final key = chatType.name;
    _chatControllers[key]?.close();
    _chatControllers.remove(key);

    final controller = StreamController<List<ChatModel>>.broadcast();
    _chatControllers[key] = controller;

    getChatsByTypeOnly(chatType).then((chats) {
      if (!controller.isClosed) controller.add(chats);
    });

    return controller.stream;
  }

  // ─── fetchUserChats ───────────────────────────────────────────────────────

  @override
  Future<List<ChatModel>> fetchUserChats(String currentUserId) async {
    try {
      final response = await dio.get('${getEndpoint()}/user/$currentUserId');
      if (response.data['success'] == true) {
        final List data = response.data['data'];
        return data.map((e) => ChatModel.fromJson(e)).toList();
      }
      throw response.data['message'] ?? 'Failed to fetch chats';
    } catch (e) {
      throw handleException(e);
    }
  }

  // ─── fetchMessages ────────────────────────────────────────────────────────

  @override
  Future<List<MessageModel>> fetchMessages(String chatId) async {
    try {
      final response = await dio.get('${getEndpoint()}/$chatId/messages');

      //print('fetchMessages response: ${response.data}'); // Debug log

      if (response.data['success'] == true) {
        final List data = response.data['data'];
        return data.map((e) => MessageModel.fromJson(e)).toList();
      }
      throw response.data['message'] ?? 'Failed to fetch messages';
    } catch (e) {
      throw handleException(e);
    }
  }

  // ─── markMessagesAsSeen ───────────────────────────────────────────────────

  @override
  Future<void> markMessagesAsSeen(String chatId, String currentUserId) async {
    try {
      final response = await dio.put(
        '${getEndpoint()}/$chatId/read',
        data: {'currentUserId': currentUserId},
      );
      if (response.data['success'] != true) {
        throw response.data['message'] ?? 'Failed to mark as seen';
      }
    } catch (e) {
      throw handleException(e);
    }
  }

  // ─── createChat ───────────────────────────────────────────────────────────

  @override
  Future<ChatModel?> createChat(ChatModel chat) async {
    try {
      final response = await dio.post(
        getEndpoint(),
        data: chat.toJson(),
      );
      if (response.data['success'] == true) {
        return ChatModel.fromJson(response.data['data']);
      }
      throw response.data['message'] ?? 'Failed to create chat';
    } catch (e) {
      throw handleException(e);
    }
  }

  // ─── sendMessage ──────────────────────────────────────────────────────────

  @override
  Future<String> sendMessage(String chatId, MessageModel message) async {
    try {
      String sentId;

      if (_hubConnection?.state == HubConnectionState.Connected) {
        await _hubConnection!.invoke('SendMessage', args: [chatId, message.toMap()]);
        sentId = message.id;
      } else {
        // Fallback: REST
        final response = await dio.post(
          '${getEndpoint()}/$chatId/messages',
          data: message.toMap(),
        );
        if (response.data['success'] == true) {
          sentId = response.data['data']['id'] ?? message.id;
        } else {
          throw response.data['message'] ?? 'Failed to send message';
        }
      }

      _lastSentMessageId = sentId;

      return sentId;
    } catch (e) {
      throw handleException(e);
    }
  }

  // ─── getChatsByType ───────────────────────────────────────────────────────

  @override
  Future<List<ChatModel>> getChatsByType(
      String currentUserId, ChatType chatType) async {
    try {
      final response = await dio.get(
        '${getEndpoint()}/user/$currentUserId/filter/${chatType.name}',
      );
      if (response.data['success'] == true) {
        final List data = response.data['data'];
        return data.map((e) => ChatModel.fromJson(e)).toList();
      }
      throw response.data['message'] ?? 'Failed to fetch chats by type';
    } catch (e) {
      throw handleException(e);
    }
  }

  // ─── getChatsByTypeOnly ───────────────────────────────────────────────────

  @override
  Future<List<ChatModel>> getChatsByTypeOnly(ChatType chatType) async {
    try {
      final userId = UserController.instance.user.value.id;
      final response = await dio.get('${getEndpoint()}/user/$userId/type/${chatType.name}');

      //print('getChatsByTypeOnly response: ${response.data}'); // Debug log

      if (response.data['success'] == true) {
        final List data = response.data['data'];
        return data.map((e) => ChatModel.fromJson(e)).toList();
      }
      throw response.data['message'] ?? 'Failed to fetch chats';
    } catch (e) {
      throw handleException(e);
    }
  }

  // ─── getChatById ──────────────────────────────────────────────────────────

  @override
  Future<ChatModel> getChatById(String chatId) async {
    try {
      final response = await dio.get('${getEndpoint()}/$chatId');
      if (response.data['success'] == true) {
        return ChatModel.fromJson(response.data['data']);
      }
      throw response.data['message'] ?? 'Chat not found';
    } catch (e) {
      throw handleException(e);
    }
  }

  // ─── markChatAsRead ───────────────────────────────────────────────────────

  @override
  Future<void> markChatAsRead(String chatId) async {
    // Fix 5: markMessagesAsSeen ile aynı endpoint, userId oradan geliyor
    await markMessagesAsSeen(chatId, '');
  }

  // ─── Dispose ─────────────────────────────────────────────────────────────

  @override
  void dispose() {
    super.dispose();
    for (final c in _messageControllers.values) c.close();
    for (final c in _chatControllers.values) c.close();
    _hubConnection?.stop();
  }
}