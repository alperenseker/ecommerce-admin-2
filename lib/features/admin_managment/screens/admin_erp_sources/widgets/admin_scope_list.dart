import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:t_utils/t_utils.dart';

import '../../../../../utils/constants/text_strings.dart';
import '../../../../erp_management/controllers/app_scope_controller.dart';
import '../../../controller/admin_erp_source_controller.dart';
import '../../../models/admin_user_model.dart';

/// Yönetici listesi ve şirket çoklu seçimi.
///
/// Her satır bir yönetici hesabı; şirketler **onay kutusu** listesi.
/// `superAdmin` satırında kutular kapalıdır ve "tüm şirketler" yazar
/// (karar K4 — superAdmin muaf, atama tablosuna bakılmaz).
class AdminScopeList extends StatelessWidget {
  const AdminScopeList({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AdminErpSourceController>();

    return Obx(() {
      if (controller.loading.value) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TShimmer(width: double.infinity, height: 90),
            SizedBox(height: TSizes().spaceBtwItems),
            const TShimmer(width: double.infinity, height: 90),
          ],
        );
      }

      if (controller.loadError.value.isNotEmpty) {
        return TContainer(
          padding: EdgeInsets.all(TSizes().defaultSpace),
          child: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange.shade700),
              SizedBox(width: TSizes().spaceBtwItems),
              Expanded(child: Text(controller.loadError.value)),
              TextButton(
                onPressed: () => controller.load(),
                child: Text(TTexts.refresh.tr),
              ),
            ],
          ),
        );
      }

      if (controller.admins.isEmpty) {
        return TContainer(
          padding: EdgeInsets.all(TSizes().defaultSpace),
          child: Text(TTexts.adminScopeEmpty.tr),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kapsamın ne zaman yürürlüğe girdiğini söyleyen not: Faz 18'in
          // kapsam önbelleği kısa ömürlü, ama "anında" da değil.
          TContainer(
            padding: EdgeInsets.all(TSizes().md),
            backgroundColor: TColors().primary.withValues(alpha: 0.08),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 18, color: TColors().primary),
                SizedBox(width: TSizes().spaceBtwItems),
                Expanded(
                  child: Text(
                    TTexts.adminScopeEffectNote.tr,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: TSizes().spaceBtwSections),
          ...controller.admins.map(
            (admin) => Padding(
              padding: EdgeInsets.only(bottom: TSizes().spaceBtwItems),
              child: _AdminScopeCard(admin: admin),
            ),
          ),
        ],
      );
    });
  }
}

class _AdminScopeCard extends StatefulWidget {
  const _AdminScopeCard({required this.admin});

  final AdminUserModel admin;

  @override
  State<_AdminScopeCard> createState() => _AdminScopeCardState();
}

class _AdminScopeCardState extends State<_AdminScopeCard> {
  late Set<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.admin.erpSourceIds.toSet();
  }

  @override
  void didUpdateWidget(covariant _AdminScopeCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Kaydettikten (ya da listeyi tazeledikten) sonra sunucudaki gerçekle
    // hizala; yerel seçim sessizce sunucudan ayrılmasın.
    if (oldWidget.admin.erpSourceIds.join(',') !=
        widget.admin.erpSourceIds.join(',')) {
      _selected = widget.admin.erpSourceIds.toSet();
    }
  }

  bool get _dirty {
    final saved = widget.admin.erpSourceIds.toSet();
    return saved.length != _selected.length ||
        !saved.every(_selected.contains);
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AdminErpSourceController>();
    final scope = AppScopeController.instance;
    final admin = widget.admin;

    return TContainer(
      padding: EdgeInsets.all(TSizes().defaultSpace),
      child: Obx(() {
        final saving = controller.savingUserId.value == admin.userId;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Başlık: ad, e-posta, rol rozeti
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.manage_accounts_outlined, size: 20, color: TColors().primary),
                SizedBox(width: TSizes().spaceBtwItems),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        admin.fullName,
                        style: Theme.of(context).textTheme.titleLarge,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        admin.email,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall!
                            .apply(color: TColors().darkGrey),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                _RoleChip(role: admin.role, isExempt: admin.isExempt),
                if (!admin.isActive) ...[
                  SizedBox(width: TSizes().sm),
                  _Tag(label: TTexts.inactive.tr, color: TColors().darkGrey),
                ],
              ],
            ),
            SizedBox(height: TSizes().spaceBtwItems),
            Divider(color: TColors().grey),
            SizedBox(height: TSizes().spaceBtwItems),

            if (admin.isExempt) ...[
              // superAdmin: seçim kapalı, "tüm şirketler".
              Row(
                children: [
                  Icon(Icons.check_circle, size: 18, color: TColors().primary),
                  SizedBox(width: TSizes().spaceBtwItems / 2),
                  Expanded(
                    child: Text(
                      TTexts.adminScopeAllCompanies.tr,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium!
                          .apply(color: TColors().primary),
                    ),
                  ),
                ],
              ),
              SizedBox(height: TSizes().spaceBtwItems / 2),
              Text(
                TTexts.adminScopeSuperAdminNote.tr,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall!
                    .apply(color: TColors().darkGrey),
              ),
            ] else ...[
              Text(
                TTexts.adminScopeCompanies.tr,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              SizedBox(height: TSizes().spaceBtwItems / 2),

              if (controller.sources.isEmpty)
                Text(TTexts.erpSourcesEmpty.tr)
              else
                Wrap(
                  spacing: TSizes().spaceBtwItems,
                  runSpacing: TSizes().sm,
                  children: controller.sources.map((source) {
                    final checked = _selected.contains(source.id);
                    return SizedBox(
                      width: 260,
                      child: CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: checked,
                        // Kaydetme sürerken kilitli; yoksa kullanıcı yarım
                        // yolda seçim değiştirip hangi listenin gittiğini
                        // bilemez.
                        onChanged: saving
                            ? null
                            : (value) => setState(() {
                                  if (value == true) {
                                    _selected.add(source.id);
                                  } else {
                                    _selected.remove(source.id);
                                  }
                                }),
                        title: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: scope.sourceColor(source.id),
                                shape: BoxShape.circle,
                              ),
                            ),
                            SizedBox(width: TSizes().sm),
                            Expanded(
                              child: Text(
                                source.displayName,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (!source.isActive)
                              _Tag(
                                label: TTexts.inactive.tr,
                                color: TColors().darkGrey,
                              ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),

              SizedBox(height: TSizes().spaceBtwItems),

              // Atamasız admin uyarısı: boş panelin sebebi görünsün.
              if (_selected.isEmpty)
                Row(
                  children: [
                    Icon(Icons.warning_amber_rounded,
                        size: 18, color: Colors.orange.shade700),
                    SizedBox(width: TSizes().spaceBtwItems / 2),
                    Expanded(
                      child: Text(
                        TTexts.adminScopeNoneWarning.tr,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall!
                            .apply(color: Colors.orange.shade800),
                      ),
                    ),
                  ],
                ),

              SizedBox(height: TSizes().spaceBtwItems),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (_dirty && !saving)
                    TextButton(
                      onPressed: () => setState(
                          () => _selected = admin.erpSourceIds.toSet()),
                      child: Text(TTexts.cancel.tr),
                    ),
                  SizedBox(width: TSizes().spaceBtwItems),
                  ElevatedButton(
                    onPressed: (!_dirty || saving)
                        ? null
                        : () => controller.save(admin, _selected.toList()),
                    child: saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(TTexts.save.tr),
                  ),
                ],
              ),
            ],
          ],
        );
      }),
    );
  }
}

class _RoleChip extends StatelessWidget {
  const _RoleChip({required this.role, required this.isExempt});

  final String role;
  final bool isExempt;

  @override
  Widget build(BuildContext context) {
    final color = isExempt ? Colors.deepPurple : TColors().primary;
    return _Tag(label: role, color: color);
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(TSizes().borderRadiusSm),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}
