import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../features/authentication/controllers/account_switch_controller.dart';
import '../../../../../features/authentication/models/saved_account_model.dart';
import '../../../../../features/personalization/controllers/user_controller.dart';
import '../../../../../utils/constants/text_strings.dart';

/// Kenar menüsündeki **hesap değiştirici** (Faz 32).
///
/// Üstte oturumu açık olan hesap; dokununca bu cihazda saklı diğer hesaplar
/// açılır ve tek tıkla aralarında geçilir (Instagram'daki gibi). En altta
/// "hesap ekle" var: mevcut oturumu kapatmadan giriş ekranını açar.
///
/// Görsel ayrıntı: liste satırında hesabın **şirketleri** de yazıyor - her
/// yönetici farklı şirketleri gördüğü için geçişten önce hangi hesabın
/// hangi şirkete baktığı görünsün.
class TAccountSwitcher extends StatelessWidget {
  const TAccountSwitcher({super.key});

  @override
  Widget build(BuildContext context) {
    // GeneralBindings'te kayıtlı (lazyPut, fenix): ilk çağrıda kurulur.
    final controller = Get.find<AccountSwitchController>();
    // Panel çizildi: profil ve şirket kapsamı ayakta, anlık görüntü izlenebilir.
    controller.ensureWatchers();

    // Kenar menüsü görünüyorsa "hesap ekle" kipinden çıkılmış demektir.
    // Vazgeçme düğmesi bunu zaten temizliyor, ama tarayıcının geri düğmesiyle
    // de dönülebiliyor; bayrak asılı kalmasın.
    if (controller.addAccountMode.value) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => controller.addAccountMode.value = false,
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: TSizes().defaultSpace),
      child: Obx(() {
        final user = UserController.instance.user.value;
        final others = controller.otherAccounts;
        final open = controller.expanded.value;

        return Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(TSizes().borderRadiusMd),
            border: Border.all(color: TColors().grey.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// Aktif hesap - dokununca liste açılır/kapanır
              InkWell(
                borderRadius: BorderRadius.circular(TSizes().borderRadiusMd),
                onTap: () => controller.expanded.value = !open,
                child: Padding(
                  padding: EdgeInsets.all(TSizes().sm),
                  child: Row(
                    children: [
                      _AccountAvatar(
                        image: user.profilePicture,
                        initials: _initialsOf(user.fullName, user.email),
                        size: 34,
                      ),
                      SizedBox(width: TSizes().sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              user.fullName.trim().isEmpty ? user.email : user.fullName.trim(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium!
                                  .apply(color: TColors().white, fontWeightDelta: 2),
                            ),
                            Text(
                              user.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall!
                                  .apply(color: TColors().grey),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        open ? Iconsax.arrow_up_2 : Iconsax.arrow_swap_horizontal,
                        size: 18,
                        color: TColors().grey,
                      ),
                    ],
                  ),
                ),
              ),

              /// Saklı hesaplar + "hesap ekle"
              if (open) ...[
                Divider(height: 1, color: TColors().grey.withValues(alpha: 0.35)),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: TSizes().sm, vertical: TSizes().xs),
                  child: Text(
                    TTexts.accountSwitchTitle.tr,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall!
                        .apply(color: TColors().grey, letterSpacingDelta: 1.1),
                  ),
                ),
                ...others.map(
                  (account) => _SavedAccountTile(
                    account: account,
                    controller: controller,
                  ),
                ),
                if (others.isEmpty)
                  Padding(
                    padding: EdgeInsets.fromLTRB(TSizes().sm, 0, TSizes().sm, TSizes().sm),
                    child: Text(
                      TTexts.accountSwitchEmpty.tr,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall!
                          .apply(color: TColors().grey),
                    ),
                  ),

                /// Hesap ekle
                InkWell(
                  onTap: controller.switching.value ? null : () => controller.startAddAccount(),
                  child: Padding(
                    padding: EdgeInsets.all(TSizes().sm),
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: TColors().grey.withValues(alpha: 0.6)),
                          ),
                          child: Icon(Iconsax.add, size: 16, color: TColors().grey),
                        ),
                        SizedBox(width: TSizes().sm),
                        Expanded(
                          child: Text(
                            TTexts.accountAdd.tr,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium!
                                .apply(color: TColors().white),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                /// Kayıtların yalnız bu cihazda durduğu uyarısı
                Padding(
                  padding: EdgeInsets.fromLTRB(TSizes().sm, 0, TSizes().sm, TSizes().sm),
                  child: Text(
                    TTexts.accountStoredLocally.tr,
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall!
                        .apply(color: TColors().grey.withValues(alpha: 0.8)),
                  ),
                ),
              ],
            ],
          ),
        );
      }),
    );
  }

  static String _initialsOf(String fullName, String email) {
    final source = fullName.trim().isNotEmpty
        ? fullName.trim()
        : (email.contains('@') ? email.split('@').first : email);
    if (source.isEmpty) return '?';
    final parts = source.split(RegExp(r'[\s._-]+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }
}

/// Saklı bir hesabın satırı: tıkla geç, çöp kutusuyla listeden çıkar.
class _SavedAccountTile extends StatelessWidget {
  const _SavedAccountTile({required this.account, required this.controller});

  final SavedAccountModel account;
  final AccountSwitchController controller;

  @override
  Widget build(BuildContext context) {
    final companies = account.companies.where((c) => c.trim().isNotEmpty).toList();

    return InkWell(
      onTap: controller.switching.value ? null : () => controller.switchTo(account),
      child: Padding(
        padding: EdgeInsets.all(TSizes().sm),
        child: Row(
          children: [
            _AccountAvatar(
              image: account.profileImage,
              initials: account.initials,
              size: 28,
            ),
            SizedBox(width: TSizes().sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          account.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium!
                              .apply(color: TColors().white),
                        ),
                      ),
                      // Parolası saklı değil: geçiş giriş ekranına götürür.
                      if (!account.hasCredentials)
                        Padding(
                          padding: EdgeInsets.only(left: TSizes().xs),
                          child: Tooltip(
                            message: TTexts.accountNeedsPassword.tr,
                            child: Icon(Iconsax.lock_1, size: 13, color: Colors.orange.shade300),
                          ),
                        ),
                    ],
                  ),
                  Text(
                    account.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall!.apply(color: TColors().grey),
                  ),
                  if (companies.isNotEmpty)
                    Text(
                      companies.join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall!
                          .apply(color: TColors().primary),
                    ),
                ],
              ),
            ),
            IconButton(
              tooltip: TTexts.accountRemove.tr,
              splashRadius: 16,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              icon: Icon(Iconsax.trash, size: 15, color: TColors().grey),
              onPressed: () => _confirmRemove(context),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmRemove(BuildContext context) {
    TDialogs.defaultDialog(
      context: context,
      title: TTexts.accountRemove.tr,
      confirmText: TTexts.accountRemove.tr,
      onConfirm: () {
        controller.forget(account.userId);
        Get.back();
      },
      content: Text(TTexts.accountRemoveConfirm.trParams({'email': account.email})),
    );
  }
}

/// Profil görseli; yoksa baş harfler.
class _AccountAvatar extends StatelessWidget {
  const _AccountAvatar({required this.image, required this.initials, required this.size});

  final String image;
  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (image.trim().isNotEmpty) {
      return ClipOval(
        child: Image.network(
          image,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _fallback(),
        ),
      );
    }
    return _fallback();
  }

  Widget _fallback() {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: TColors().primary.withValues(alpha: 0.25),
        border: Border.all(color: TColors().primary.withValues(alpha: 0.6)),
      ),
      child: Text(
        initials,
        style: TextStyle(
          color: TColors().white,
          fontSize: size * 0.38,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
