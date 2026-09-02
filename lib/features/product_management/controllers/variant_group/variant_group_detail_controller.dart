import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_overlay_notification/t_overlay_notification.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../data/repositories/variant_groups/variant_groups_repository.dart';
import '../../../../routes/routes.dart';
import '../../../../utils/constants/text_strings.dart';
import '../../models/variant_group_model.dart';
import 'variant_group_controller.dart';

/// Controller for the Variant Group detail screen (members management).
/// Recreated on every navigation by its binding so route params are re-read.
class VariantGroupDetailController extends GetxController {
  static VariantGroupDetailController get instance => Get.find();

  final VariantGroupsRepository repository = Get.find<VariantGroupsRepository>();

  /// Group parent id; comes from route parameters, changes after "make parent".
  final RxString parentProductId = ''.obs;

  final RxList<VariantGroupMemberModel> members = <VariantGroupMemberModel>[].obs;
  final RxBool isLoading = false.obs;

  // ── Add-members dialog state ──────────────────────────────────────────────
  final addSearchField = TextEditingController();
  final RxBool addSearchLoader = false.obs;
  final RxList<VariantProductPickModel> addSearchResults = <VariantProductPickModel>[].obs;
  final RxList<VariantProductPickModel> addSelected = <VariantProductPickModel>[].obs;

  // Auto-suggested sibling variants (base-name search on the parent product)
  final RxBool addSuggestionsLoading = false.obs;
  final RxList<VariantProductPickModel> addSuggestions = <VariantProductPickModel>[].obs;

  VariantGroupMemberModel? get parentMember =>
      members.firstWhereOrNull((m) => m.isParent);

  /// **Grubun şirketi** = parent'ın şirketi (Faz 20: grup tek şirketli).
  /// Üye seçicisi bunu kullanıyor: başka şirketin ürünü eklenirse API 400
  /// döner, o yüzden listede hiç gösterilmiyor.
  String? get groupErpSource =>
      parentMember?.erpSource ??
      members.firstWhereOrNull((m) => (m.erpSource ?? '').isNotEmpty)?.erpSource;

  @override
  void onInit() {
    super.onInit();
    parentProductId.value = Get.parameters['parentProductId'] ?? '';
    if (parentProductId.value.isNotEmpty) {
      fetchMembers();
    }
  }

  @override
  void onClose() {
    addSearchField.dispose();
    super.onClose();
  }

  Future<void> fetchMembers() async {
    try {
      isLoading.value = true;
      final items = await repository.fetchGroupMembers(parentProductId.value);
      members.assignAll(items);
    } catch (e) {
      final context = Get.overlayContext;
      if (context != null) {
        TNotificationOverlay.error(context: context, title: e.toString());
      }
      // Group no longer exists (dissolved elsewhere) → back to the list
      Get.offNamed(TRoutes.variantGroups);
    } finally {
      isLoading.value = false;
    }
  }

  /// Refreshes the list screen table if it is alive (so counts stay correct).
  void _refreshListScreen() {
    if (Get.isRegistered<VariantGroupController>()) {
      VariantGroupController.instance.refreshData();
    }
  }

  // ── Remove member ─────────────────────────────────────────────────────────

  void confirmAndRemoveMember(VariantGroupMemberModel member) {
    final context = Get.overlayContext;
    if (context == null) return;

    // Removing one of the last two members dissolves the whole group
    final dissolvesGroup = members.length <= 2;

    TDialogs.defaultDialog(
      context: context,
      title: TTexts.variantMemberRemove.tr,
      confirmText: TTexts.variantMemberRemove.tr,
      content: Text(dissolvesGroup
          ? TTexts.variantMemberRemoveDissolvesConfirm.trParams({'name': member.name})
          : TTexts.variantMemberRemoveConfirm.trParams({'name': member.name})),
      onConfirm: () async {
        Navigator.of(context).pop();
        try {
          TFullScreenLoader.popUpCircular();
          await repository.removeMember(
              parentProductId: parentProductId.value, productId: member.productId);
          TFullScreenLoader.stopLoading();
          _refreshListScreen();

          if (context.mounted) {
            TNotificationOverlay.success(
                context: context,
                title: TTexts.variantMemberRemoved.tr,
                subTitle: TTexts.variantMemberRemovedNote.tr);
          }

          if (dissolvesGroup) {
            Get.offNamed(TRoutes.variantGroups);
            return;
          }

          // Parent removal promotes another member → follow the new parent
          if (member.isParent) {
            final newParent =
                members.firstWhereOrNull((m) => !m.isParent && m.productId != member.productId);
            if (newParent != null) parentProductId.value = newParent.productId;
          }
          await fetchMembers();
        } catch (e) {
          TFullScreenLoader.stopLoading();
          if (context.mounted) {
            TNotificationOverlay.error(context: context, title: e.toString());
          }
        }
      },
    );
  }

  // ── Change parent ─────────────────────────────────────────────────────────

  void confirmAndMakeParent(VariantGroupMemberModel member) {
    final context = Get.overlayContext;
    if (context == null || member.isParent) return;

    TDialogs.defaultDialog(
      context: context,
      title: TTexts.variantMakeParent.tr,
      confirmText: TTexts.variantMakeParent.tr,
      content: Text(TTexts.variantMakeParentConfirm.trParams({'name': member.name})),
      onConfirm: () async {
        Navigator.of(context).pop();
        try {
          TFullScreenLoader.popUpCircular();
          await repository.changeParent(
              parentProductId: parentProductId.value, newParentProductId: member.productId);
          parentProductId.value = member.productId;
          TFullScreenLoader.stopLoading();
          _refreshListScreen();
          if (context.mounted) {
            TNotificationOverlay.success(
                context: context, title: TTexts.variantParentChanged.tr);
          }
          await fetchMembers();
        } catch (e) {
          TFullScreenLoader.stopLoading();
          if (context.mounted) {
            TNotificationOverlay.error(context: context, title: e.toString());
          }
        }
      },
    );
  }

  // ── Reorder members ───────────────────────────────────────────────────────

  /// Moves the member one position up/down and persists sort orders (0..n-1).
  Future<void> moveMember(VariantGroupMemberModel member, int delta) async {
    final index = members.indexWhere((m) => m.productId == member.productId);
    final newIndex = index + delta;
    if (index < 0 || newIndex < 0 || newIndex >= members.length) return;

    // Optimistic local reorder
    final reordered = List<VariantGroupMemberModel>.from(members);
    reordered.removeAt(index);
    reordered.insert(newIndex, member);
    members.assignAll(reordered);

    try {
      await repository.updateSortOrders(
        parentProductId: parentProductId.value,
        sortOrders: {
          for (var i = 0; i < reordered.length; i++) reordered[i].productId: i,
        },
      );
    } catch (e) {
      final context = Get.overlayContext;
      if (context != null) {
        TNotificationOverlay.error(context: context, title: e.toString());
      }
      await fetchMembers(); // roll back to server state
    }
  }

  // ── Dissolve group ────────────────────────────────────────────────────────

  void confirmAndDissolveGroup() {
    final context = Get.overlayContext;
    if (context == null) return;

    final parentName = parentMember?.name ?? parentProductId.value;
    TDialogs.defaultDialog(
      context: context,
      title: TTexts.variantGroupDissolve.tr,
      confirmText: TTexts.variantGroupDissolve.tr,
      content: Text(TTexts.variantGroupDissolveConfirm.trParams({'name': parentName})),
      onConfirm: () async {
        Navigator.of(context).pop();
        try {
          TFullScreenLoader.popUpCircular();
          await repository.dissolveGroup(parentProductId.value);
          TFullScreenLoader.stopLoading();
          _refreshListScreen();
          if (context.mounted) {
            TNotificationOverlay.success(
                context: context,
                title: TTexts.variantGroupDissolved.tr,
                subTitle: TTexts.variantGroupDissolvedNote.tr);
          }
          Get.offNamed(TRoutes.variantGroups);
        } catch (e) {
          TFullScreenLoader.stopLoading();
          if (context.mounted) {
            TNotificationOverlay.error(context: context, title: e.toString());
          }
        }
      },
    );
  }

  // ── Add-members dialog ────────────────────────────────────────────────────

  void resetAddDialog() {
    addSearchField.clear();
    addSearchLoader.value = false;
    addSearchResults.clear();
    addSelected.clear();
    addSuggestions.clear();
  }

  /// Loads suggested sibling variants: searches the parent's base name and
  /// hides products that are already members of this group.
  Future<void> loadAddSuggestions() async {
    final parent = parentMember;
    if (parent == null) return;
    try {
      addSuggestionsLoading.value = true;
      final query = variantBaseQuery(parent.name, design: parent.design, color: parent.color);
      final results =
          await repository.searchProducts(query, erpSource: groupErpSource);
      addSuggestions.assignAll(
          results.where((p) => !members.any((m) => m.productId == p.productId)));
    } catch (_) {
      // Suggestions are best-effort; manual search is always available.
      addSuggestions.clear();
    } finally {
      addSuggestionsLoading.value = false;
    }
  }

  Future<void> searchPickerProducts(String query) async {
    if (query.trim().isEmpty) return;
    try {
      addSearchLoader.value = true;
      final results = await repository.searchProducts(
        query.trim(),
        erpSource: groupErpSource,
      );
      // Hide products that already belong to this group
      addSearchResults.assignAll(results.where(
          (p) => !members.any((m) => m.productId == p.productId)));
    } catch (e) {
      final context = Get.overlayContext;
      if (context == null) return;
      TNotificationOverlay.error(context: context, title: e.toString());
    } finally {
      addSearchLoader.value = false;
    }
  }

  void toggleAddSelection(VariantProductPickModel product) {
    final existingIndex = addSelected.indexWhere((p) => p.productId == product.productId);
    if (existingIndex >= 0) {
      addSelected.removeAt(existingIndex);
    } else {
      addSelected.add(product);
    }
  }

  bool isSelectedForAdd(String productId) =>
      addSelected.any((p) => p.productId == productId);

  /// Adds the selected products to the group. Returns true on success so the
  /// dialog can close itself.
  Future<bool> submitAddMembers() async {
    final context = Get.overlayContext;
    if (addSelected.isEmpty) {
      if (context != null) {
        TNotificationOverlay.warning(
            context: context, title: TTexts.variantSelectAtLeastOne.tr);
      }
      return false;
    }

    try {
      TFullScreenLoader.popUpCircular();
      await repository.addMembers(
        parentProductId: parentProductId.value,
        productIds: addSelected.map((p) => p.productId).toList(),
      );
      TFullScreenLoader.stopLoading();
      _refreshListScreen();
      if (context != null && context.mounted) {
        TNotificationOverlay.success(
            context: context, title: TTexts.variantMembersAdded.tr);
      }
      await fetchMembers();
      return true;
    } catch (e) {
      TFullScreenLoader.stopLoading();
      if (context != null && context.mounted) {
        TNotificationOverlay.error(context: context, title: e.toString());
      }
      return false;
    }
  }
}
