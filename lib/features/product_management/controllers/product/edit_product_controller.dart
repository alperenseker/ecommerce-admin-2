import 'package:cwt_ecommerce_admin_panel/data/repositories/media/media_repository.dart';
import 'package:cwt_ecommerce_admin_panel/features/media/controllers/media_controller.dart';
import 'package:cwt_ecommerce_admin_panel/features/media/models/image_model.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:t_utils/t_utils.dart';
import 'package:t_overlay_notification/t_overlay_notification.dart';

// Import necessary controllers, models, and utility classes
import '../../../../data/repositories/products/products_repository.dart';
import '../../../../routes/routes.dart';
import '../../../../utils/constants/enums.dart';
import '../../../../utils/constants/image_strings.dart';

import '../../../../utils/constants/text_strings.dart';
import '../../../data_management/controllers/category/category_controller.dart';
import '../../../data_management/models/brand_model.dart';
import '../../../data_management/models/category_model.dart';
import '../../../personalization/controllers/user_controller.dart';
import '../../models/product_model.dart';
import '../../models/sales_unit_model.dart';
import 'product_attributes_controller.dart';
import 'product_controller.dart';
import 'product_images_controller.dart';
import 'product_variations_controller.dart';
import 'sales_unit_service.dart';

class EditProductController extends GetxController {
  static EditProductController get instance => Get.find();

  final isActive = true.obs;
  final isLoading = false.obs;
  final publishProduct = true.obs;
  final productType = ProductType.simple.obs;

  final repository = Get.find<ProductRepository>();
  final stockPriceFormKey = GlobalKey<FormState>();
  final titleDescriptionFormKey = GlobalKey<FormState>();
  final variationsController = Get.put(ProductVariationController());
  final attributesController = Get.put(ProductAttributesController());
  final imagesController = Get.put(ProductImagesController());
  final productController = Get.put(ProductController());
  final categoryController = Get.put(CategoryController());
  final mediaRepository = Get.find<MediaRepository>();
  final mediaController = Get.find<MediaController>();

  // Text editing controllers for input fields
  TextEditingController sku = TextEditingController();
  TextEditingController title = TextEditingController();
  TextEditingController stock = TextEditingController();
  TextEditingController price = TextEditingController();
  TextEditingController salePrice = TextEditingController();
  TextEditingController description = TextEditingController();
  TextEditingController shortDescription = TextEditingController();
  TextEditingController brandTextField = TextEditingController();
  TextEditingController retailerTextField = TextEditingController();

  // New API fields
  TextEditingController unitsPerBox = TextEditingController();
  TextEditingController weightNet = TextEditingController();
  TextEditingController weightGross = TextEditingController();
  TextEditingController volume = TextEditingController();

  // ── FAZ 37: satış birimi ────────────────────────────────────────────────
  // Ürün PUT'una GİRMEZ (API 400 verir): `PUT /api/products/sales-units`
  // ile yazılır (SalesUnitService). Formun tek "Kaydet" düğmesi ikisini de
  // yazar; satış birimi değişmediyse o uç hiç çağrılmaz.
  final salesUnitFormKey = GlobalKey<FormState>();
  final salesUnitName = TextEditingController();
  final salesUnitSize = TextEditingController();
  final minOrderQty = TextEditingController();
  final orderStep = TextEditingController();
  final unitsPerPallet = TextEditingController();

  /// Önizleme ve "kaldır" düğmesi alanlar değiştikçe yeniden çizilsin.
  late final Listenable salesUnitFields = Listenable.merge(
      [salesUnitName, salesUnitSize, minOrderQty, orderStep, unitsPerPallet]);

  // This will store the list of tags
  RxList<String> tags = <String>[].obs;
  final FocusNode tagFocusNode = FocusNode();
  TextEditingController tagTextField = TextEditingController();

  // Rx observables for selected brand and categories
  final Rx<BrandModel?> selectedBrand = Rx<BrandModel?>(null);
  Rx<CategoryModel?> selectedCategory = Rx<CategoryModel?>(null);

  final Rx<String> productId = ''.obs;
  final Rx<ProductModel> product = ProductModel.empty().obs;

  @override
  void onInit() {
    super.onInit();
    product.value = Get.arguments ?? ProductModel.empty();
    productId.value = Get.parameters['id'] ?? '';
    init(); // call your existing init() directly here
  }

  /// Fetch Product Details
  Future<void> init() async {
    try {
      // Set loading state while initializing data
      isLoading.value = true;

      // If product is empty, fetch using product Id from Api
      if (product.value.id.isEmpty) {
        // If Product Id is also empty, redirect
        if (productId.value.isEmpty) Get.offNamed(TRoutes.products);

        // Fetch product details
        product.value = await repository.getSingleItem(productId.value);
      }

      // Initialize Product
      await initProductData(product.value);
    } catch (e) {
      if (kDebugMode) print(e);
    } finally {
      isLoading.value =
          false; // Set loading state back to false after initialization
    }
  }

  /// Method to add a tag if it doesn't already exist
  void addTag(String tag) {
    // Remove trailing comma and trim the tag
    String cleanedTag = tag.trim().replaceAll(',', '');

    // Check if tag is not empty and doesn't already exist in the list
    if (cleanedTag.isNotEmpty && !tags.contains(cleanedTag)) {
      tags.add(cleanedTag.trim().toLowerCase());
      tagTextField.clear();
      FocusScope.of(Get.context!).requestFocus(tagFocusNode);
    }
  }

  /// Function to handle text input
  void handleTextInput(String input) {
    // Check if input contains a comma
    if (input.endsWith(',')) {
      addTag(input); // Add the tag
    }
  }

  // Method to remove a tag
  void removeTag(String tag) {
    tags.remove(tag);
  }

  /// Method to set category values
  void setCategory(CategoryModel category) {
    selectedCategory.value = category;
  }

  /// Initialize Product Data
  Future<void> initProductData(ProductModel product) async {
    // Basic Information
    title.text = product.title;
    description.text = product.description ?? '';
    shortDescription.text = product.shortDescription ?? '';
    productType.value = product.productType.name == ProductType.simple.name
        ? ProductType.simple
        : ProductType.variable;

    // Stock & Pricing
    sku.text = product.sku ?? '';
    price.text = (product.price).toString();
    salePrice.text = (product.salePrice ?? 0).toString();

    // Thumbnail & Additional Product Images
    imagesController.selectedThumbnailImageUrl.value = product.thumbnail;
    mediaController.productImages.assignAll(
      product.images!.asMap().entries.map((entry) {
        final index = entry.key;
        final url = entry.value;

        return ImageModel(
          id: product.id,
          url: url,
          isMainImage: index == 0,
        );
      }).toList(),
    );

    stock.text = product.stock.toString();

    // New API fields
    unitsPerBox.text = product.unitsPerBox?.toString() ?? '';
    weightNet.text = product.weightNet?.toString() ?? '';
    weightGross.text = product.weightGross?.toString() ?? '';
    volume.text = product.volume?.toString() ?? '';

    // FAZ 37 — satış birimi
    fillSalesUnitFields(product);

    // Product Brand
    selectedBrand.value = product.brand;
    brandTextField.text = product.brand?.name ?? '';

    // Tags
    tags.assignAll(product.tags?.toList() ?? []);

    // Wait until categories are fetched

    if (categoryController.allItems.isEmpty) {
      await categoryController.fetchItems(); // make sure this is async
    }

    // Categories
    if (product.categoryId != null && product.categoryId!.isNotEmpty) {
      final category = CategoryController.instance.allItems
          .firstWhereOrNull((c) => c.id == product.categoryId);

      selectedCategory.value = category;
    } else {
      selectedCategory.value = null;
    }

    // Product Attributes & Variations (assuming you have a method to fetch variations in ProductVariationController)
    attributesController.productAttributes
        .assignAll(product.attributes?.toList() ?? []);
    variationsController.productVariations
        .assignAll(product.variations?.toList() ?? []);
    variationsController
        .initializeVariationControllers(product.variations?.toList() ?? []);

    // Status & Visibility
    isActive.value = product.isActive ?? true;
    publishProduct.value = product.isDraft ?? false;
  }

  // Function to create a new product
  Future<void> updateProduct() async {
    try {
      final product = this.product.value;

      // Store the old categories and brand before the update
      final oldBrand = product.brand;

      // Show progress dialog
      showProgressDialog();

      // Check Internet Connectivity
      final isConnected = await NetworkManager.instance.isConnected();
      if (!isConnected) {
        TFullScreenLoader.stopLoading();
        return;
      }

      // Validate title and description form
      if (!titleDescriptionFormKey.currentState!.validate()) {
        TFullScreenLoader.stopLoading();
        return;
      }

      // Validate stock and pricing form if ProductType = Single
      if (productType.value == ProductType.simple &&
          !stockPriceFormKey.currentState!.validate()) {
        TFullScreenLoader.stopLoading();
        return;
      }

      // FAZ 37 — "indirimli fiyat fiyattan büyük olamaz" kontrolü KALDIRILDI.
      // Fiyat 1C'nin alanı (formda salt okunur, PUT gövdesine girmiyor),
      // indirimli fiyatın formda alanı bile yok (0 başlıyor). Fiyatı 0 olan
      // her ürün (Stark'ın çoğu: varsayılan listede fiyatı yok) "0 ≤ 0"
      // yüzünden kaydedilemiyordu — satış birimi de girilemezdi.

      // FAZ 37 — satış birimi alanları. Kilitliyse (K33.2) alanlar zaten
      // kapalı ve hiçbir şey gönderilmez.
      final writeSalesUnit = SalesUnitService.canWrite;
      if (writeSalesUnit &&
          !(salesUnitFormKey.currentState?.validate() ?? true)) {
        TFullScreenLoader.stopLoading();
        return;
      }

      // Check variation data if ProductType = Variable
      if (productType.value == ProductType.variable &&
          ProductVariationController.instance.productVariations.isEmpty) {
        throw TTexts.noVariationsFound.tr;
      }
      if (productType.value == ProductType.variable) {
        final variationCheckFailed =
            ProductVariationController.instance.productVariations.any(
          (element) =>
              element.price.isNaN ||
              element.price < 0 ||
              element.salePrice.isNaN ||
              element.salePrice < 0 ||
              element.stock.isNaN ||
              element.stock < 0,
        );

        if (variationCheckFailed) throw TTexts.variationDataNotAccurate.tr;

        // Check if any of the sale price is higher or equal to the price.
        final priceValidationCheckFailed = ProductVariationController
            .instance.productVariations
            .any((element) => element.salePrice >= element.price);

        if (priceValidationCheckFailed) {
          throw TTexts.variationDiscountedPriceGreater.tr;
        }

        // Reset simple product type fields
        price.text = '';
        salePrice.text = '';
        stock.text = '';
        sku.text = '';
      }

      // Is Out of stock
      bool isOutOfStock = false;
      if (productType.value == ProductType.simple &&
          (int.tryParse(stock.text.trim()) ?? 0) < 1) {
        isOutOfStock = true;
      }

      product.title = title.text.trim();
      product.description = description.text.trim();
      product.shortDescription = shortDescription.text.trim();
      product.lowerTitle = title.text.trim().toLowerCase();
      product.sku = sku.text.trim();
      product.price = double.tryParse(price.text.trim()) ?? 0;
      product.salePrice = double.tryParse(salePrice.text.trim()) ?? 0;

      product.productType = productType.value;

      if (mediaController.productImages.isNotEmpty) {
        product.thumbnail = mediaController.productImages[0].url;
      }

      if (mediaController.productImages.isEmpty) {
        product.thumbnail = null;
      }
      product.images = mediaController.productImages.map((e) => e.url).toList();

      product.stock = int.tryParse(stock.text.trim()) ?? 0;
      product.isOutOfStock = isOutOfStock;
      product.soldQuantity = 0;

      // New API fields
      product.unitsPerBox = int.tryParse(unitsPerBox.text.trim());
      product.weightNet = double.tryParse(weightNet.text.trim());
      product.weightGross = double.tryParse(weightGross.text.trim());
      product.volume = double.tryParse(volume.text.trim());

      product.tags = tags.toList();
      product.brand = selectedBrand.value;

      product.categoryId = selectedCategory.value?.id ?? '';

      product.attributes =
          ProductAttributesController.instance.productAttributes.toList();
      product.variations =
          ProductVariationController.instance.productVariations.toList();

      product.isDraft = publishProduct.value;

      product.status = publishProduct.value ? "draft" : "published";

      product.updatedAt = DateTime.now();
      product.updatedBy = UserController.instance.user.value.id;

      // FAZ 37 — önce satış birimi: uç hep ya hiç ve doğrulaması sıkı;
      // reddedilirse ürünün diğer alanları da yazılmadan durulur. Ürün
      // PUT'u sonra başarısız olursa satış birimi yazılmış kalır ve tekrar
      // "Kaydet"te bir daha gönderilmez (değişmemiş sayılır).
      if (writeSalesUnit) {
        final pending = pendingSalesUnit;
        if (!pending.sameAs(product.salesUnitRow)) {
          final written = await SalesUnitService.save([pending]);
          if (written.isNotEmpty) product.applySalesUnit(written.first);
          price.text = product.price.toString();
          stock.text = product.stock.toString();
          fillSalesUnitFields(product);
          this.product.refresh();
        }
      }

      // Update Product List
      productController.updateItemFromLists(product);
      await Get.find<ProductRepository>().updateItem(product);

      print('Product Updated: ${product.toJson()}');

      // Update Brand & Categories Count
      await updateBrandAndCategoryCounts(
        oldBrand,
        selectedBrand.value,
        product.categoryId,
        selectedCategory.value?.id,
      );

      // After successfull update, re-order the images
      final images = mediaController.productImages.map((e) => e.url).toList();

      if (images.isNotEmpty) {
        await mediaRepository.reorderImages(
          productId: product.id,
          orderedImageUrls: images,
        );
      }
      // Close the Progress Loader
      TFullScreenLoader.stopLoading();

      // Show Success Message Loader
      showCompletionDialog();
    } catch (e) {
      TFullScreenLoader.stopLoading();
      TNotificationOverlay.error(
          context: Get.context!,
          title: TTexts.ohSnap.tr,
          subTitle: e is SalesUnitWriteException
              ? SalesUnitService.describeError(e)
              : e.toString());
    }
  }

  // ── FAZ 37: satış birimi ────────────────────────────────────────────────

  /// Alanları ürünün kayıtlı satış birimiyle doldurur.
  void fillSalesUnitFields(ProductModel product) {
    final has = product.hasSalesUnit;
    salesUnitName.text = has ? (product.salesUnitName ?? '') : '';
    salesUnitSize.text =
        has ? SalesUnitRules.editText(product.salesUnitSize!) : '';
    minOrderQty.text = has ? (product.minOrderQty?.toString() ?? '') : '';
    orderStep.text = has ? (product.orderStep?.toString() ?? '') : '';
    unitsPerPallet.text = has ? (product.unitsPerPallet?.toString() ?? '') : '';
    _savedSalesUnitTexts = _salesUnitTexts;
  }

  List<String> get _salesUnitTexts => [
        salesUnitName,
        salesUnitSize,
        minOrderQty,
        orderStep,
        unitsPerPallet,
      ].map((c) => c.text.trim()).toList();

  /// Son yüklenen/kaydedilen hâlin metinleri ("kaydedilmemiş değişiklik var mı").
  List<String> _savedSalesUnitTexts = const ['', '', '', '', ''];

  /// Alanlar kayıtlı hâlden farklı mı (bölümün kaydet düğmesi buna bakar).
  bool get salesUnitDirty {
    final now = _salesUnitTexts;
    for (var i = 0; i < now.length; i++) {
      if (now[i] != _savedSalesUnitTexts[i]) return true;
    }
    return false;
  }

  final isSavingSalesUnit = false.obs;

  /// Bölümün **kendi** kaydı: yalnız satış birimini yazar, ürün PUT'unu
  /// çağırmaz — formun başka bir alanındaki doğrulama hatası (ör. boş
  /// açıklama) ambalaj girişini engellemez. Düğme ilk olarak kısa açıklama
  /// zorunluyken kondu (Stark'ın 1.270 ürününün hepsinde boştu); o zorunluluk
  /// 2026-10-28'de kaldırıldı. Ana "Kaydet" de değişmiş satış birimini yazar.
  Future<void> saveSalesUnitOnly() async {
    if (!SalesUnitService.canWrite || isSavingSalesUnit.value) return;
    if (!(salesUnitFormKey.currentState?.validate() ?? false)) return;

    final current = product.value;
    final pending = pendingSalesUnit;
    final context = Get.context;

    if (pending.sameAs(current.salesUnitRow)) {
      fillSalesUnitFields(current);
      if (context != null) {
        TNotificationOverlay.info(
            context: context, title: TTexts.salesUnitNoChanges.tr);
      }
      return;
    }

    try {
      isSavingSalesUnit.value = true;

      final written = await SalesUnitService.save([pending]);
      if (written.isNotEmpty) current.applySalesUnit(written.first);
      price.text = current.price.toString();
      stock.text = current.stock.toString();
      fillSalesUnitFields(current);
      product.refresh();
      productController.updateItemFromLists(current);

      final overlay = Get.context;
      if (overlay != null && overlay.mounted) {
        TNotificationOverlay.success(
            context: overlay, title: TTexts.salesUnitSavedOne.tr);
      }
    } catch (e) {
      final overlay = Get.context;
      if (overlay != null && overlay.mounted) {
        TNotificationOverlay.error(
          context: overlay,
          title: TTexts.ohSnap.tr,
          subTitle: e is SalesUnitWriteException
              ? SalesUnitService.describeError(e)
              : e.toString(),
        );
      }
    } finally {
      isSavingSalesUnit.value = false;
    }
  }

  /// "Satış birimini kaldır": beş alan boşalır; **Kaydet** ile yazılır
  /// (`salesUnitSize: null` → ürün bugünkü hâline döner).
  void clearSalesUnitFields() {
    for (final c in [salesUnitName, salesUnitSize, minOrderQty, orderStep, unitsPerPallet]) {
      c.clear();
    }
  }

  /// Alanlardaki satış birimi, gönderilecek satır olarak. Doğrulamadan
  /// sonra çağrılır; miktar boşsa satır "kaldır" satırıdır.
  SalesUnitRow get pendingSalesUnit {
    final id = product.value.id;
    final size = SalesUnitRules.parseSize(salesUnitSize.text);
    if (size == null || size.isNaN) return SalesUnitRow.clear(id);

    int? count(TextEditingController c) {
      final value = SalesUnitRules.parseCount(c.text);
      return (value == null || value < 1) ? null : value;
    }

    return SalesUnitRow(
      productId: id,
      salesUnitName: salesUnitName.text.trim(),
      salesUnitSize: size,
      minOrderQty: count(minOrderQty),
      orderStep: count(orderStep),
      unitsPerPallet: count(unitsPerPallet),
    );
  }

  /// Ad: miktar girildiyse zorunlu.
  String? validateSalesUnitName(String? value) {
    final name = (value ?? '').trim();
    if (name.isEmpty) {
      return salesUnitSize.text.trim().isNotEmpty
          ? TTexts.salesUnitNameRequired.tr
          : null;
    }
    return SalesUnitService.nameError(name);
  }

  /// Miktar: diğer alanlardan biri doluysa zorunlu — sunucu miktarsız satırı
  /// "kaldır" sayar ve diğer alanları sessizce atardı.
  String? validateSalesUnitSize(String? value) {
    final text = value ?? '';
    if (text.trim().isEmpty) {
      final others = [salesUnitName, minOrderQty, orderStep, unitsPerPallet]
          .any((c) => c.text.trim().isNotEmpty);
      return others ? TTexts.salesUnitSizeRequired.tr : null;
    }
    return SalesUnitService.sizeError(text);
  }

  Future<void> updateBrandAndCategoryCounts(
    BrandModel? oldBrand,
    BrandModel? newBrand,
    String? oldCategoryId,
    String? newCategoryId,
  ) async {
    final categoryController = Get.put(CategoryController());

    // Adjust category count
    if (oldCategoryId != newCategoryId) {
      if (oldCategoryId != null && oldCategoryId.isNotEmpty) {
        final oldCategory = categoryController.allItems
            .firstWhereOrNull((c) => c.id == oldCategoryId);

        if (oldCategory != null) {
          oldCategory.numberOfProducts--;
          await categoryController.categoryRepository.updateSingleItemRecord(
              oldCategory.id,
              {'numberOfProducts': oldCategory.numberOfProducts});
        }
      }

      if (newCategoryId != null && newCategoryId.isNotEmpty) {
        final newCategory = categoryController.allItems
            .firstWhereOrNull((c) => c.id == newCategoryId);

        if (newCategory != null) {
          newCategory.numberOfProducts++;
          await categoryController.categoryRepository.updateSingleItemRecord(
              newCategory.id,
              {'numberOfProducts': newCategory.numberOfProducts});
        }
      }
    }
  }

  // Reset form values and flags
  void resetValues() {
    isLoading.value = false;
    productType.value = ProductType.simple;
    publishProduct.value = false;
    stockPriceFormKey.currentState?.reset();
    titleDescriptionFormKey.currentState?.reset();
    title.clear();
    description.clear();
    stock.clear();

    // New API fields
    unitsPerBox.clear();
    weightNet.clear();
    weightGross.clear();
    volume.clear();
    clearSalesUnitFields();

    price.clear();
    salePrice.clear();
    brandTextField.clear();
    selectedBrand.value = null;
    selectedCategory.value = null;
    ProductVariationController.instance.resetAllValues();
    ProductAttributesController.instance.resetProductAttributes();
  }

  // Show the progress dialog
  void showProgressDialog() {
    showDialog(
      context: Get.context!,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          title: Text(TTexts.updatingProduct.tr),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(TImages.creatingProductIllustration,
                  height: 200, width: 200),
              SizedBox(height: TSizes().spaceBtwItems),
              buildCheckbox(TTexts.thumbnailImage.tr, true),
              buildCheckbox(TTexts.additionalImages.tr, true),
              buildCheckbox(TTexts.productDataAttributesVariations.tr, true),
              buildCheckbox(TTexts.productCategories.tr, true),
              SizedBox(height: TSizes().spaceBtwItems),
              Text(TTexts.sitTightProductUploading.tr),
            ],
          ),
        ),
      ),
    );
  }

  // Build a checkbox widget
  Widget buildCheckbox(String label, bool value) {
    return Row(
      children: [
        AnimatedSwitcher(
          duration: const Duration(seconds: 2),
          child: value
              ? const Icon(CupertinoIcons.checkmark_alt_circle_fill,
                  color: Colors.blue)
              : const Icon(CupertinoIcons.checkmark_alt_circle),
        ),
        SizedBox(width: TSizes().spaceBtwItems),
        Text(label),
      ],
    );
  }

  // Show completion dialog
  void showCompletionDialog() {
    Get.dialog(
      AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: Text(TTexts.congratulations.tr),
        actions: [
          TextButton(
              onPressed: () {
                Get.back();
                Get.back();
              },
              child: Text(TTexts.goToProducts.tr))
        ],
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(TImages.productsIllustration, height: 200, width: 200),
            SizedBox(height: TSizes().spaceBtwItems),
            Text(TTexts.congratulations.tr,
                style: Theme.of(Get.context!).textTheme.headlineSmall),
            SizedBox(height: TSizes().spaceBtwItems),
            Text(TTexts.yourProductCreatedSuccessfully.tr),
          ],
        ),
      ),
    );
  }
}
