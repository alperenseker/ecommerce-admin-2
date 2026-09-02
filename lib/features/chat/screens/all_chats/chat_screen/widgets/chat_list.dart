import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../../utils/constants/text_strings.dart';
import '../../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../../../personalization/controllers/user_controller.dart';
import '../../../../controllers/chat_controller.dart';
import '../../../../models/chat_model.dart';
import '../../../../models/participant_model.dart';
import 'chat_tile.dart';

class ChatList extends StatelessWidget {
  const ChatList({super.key});

  @override
  Widget build(BuildContext context) {
    final ChatController chatController = Get.find();
    final scope = AppScopeController.instance;
    return SingleChildScrollView(
      child: Column(
        spacing: TSizes().spaceBtwItems,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TTextWithIcon(text: TTexts.chats.tr, icon: Iconsax.messages_35),
      
          /// Chats
          Obx(() {
            if (chatController.isLoading.value) return const Center(child: CircularProgressIndicator());
            if (chatController.chats.isEmpty) {
              // Faz 21 — sohbetin şirketi `chats.erp_source_id`; NULL olan
              // (**genel destek**) sohbetleri yalnız superAdmin görür.
              // Bugün canlıdaki sohbetlerin hepsi referanssız, yani genel
              // destek: `admin` boş liste görüyor ve bu bir hata değil.
              // Sebebini yazmazsak "sohbetler kayboldu" diye bildirilir.
              return Padding(
                padding: EdgeInsets.all(TSizes().defaultSpace),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      TTexts.noChatsAvailable.tr,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    if (!scope.isSuperAdmin) ...[
                      SizedBox(height: TSizes().spaceBtwItems),
                      Text(
                        scope.hasNoAssignment
                            ? TTexts.scopeNoAssignment.tr
                            : TTexts.chatGeneralSupportSuperAdminOnly.tr,
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall!
                            .apply(color: TColors().darkGrey),
                      ),
                    ],
                  ],
                ),
              );
            }
            return Obx(
              () => ListView.builder(
                shrinkWrap: true,
                itemCount: chatController.chats.length,
                itemBuilder: (context, index) {
                  ChatModel chat = chatController.chats[index];
                  ParticipantModel otherParticipant =
                      chat.participants.where((user) => user.userId != UserController.instance.user.value.id).firstOrNull ??
                          ParticipantModel(userId: '', name: '', profileImageURL: '');
      
                  return ChatTile(otherParticipant: otherParticipant, chat: chat);
                },
              ),
            );
          }),
        ],
      ),
    );
  }
}
