import 'dart:typed_data';
import '../../../features/media/models/image_model.dart';
import '../../../utils/constants/enums.dart';

abstract class MediaRepository {
  // Reorder images for a product based on the new order of image URLs
  Future<List<String>> reorderImages({
    required String productId,
    required List<String> orderedImageUrls,
  });


  /// Upload image data to storage
  Future<ImageModel> uploadImageFile(
      {required Uint8List fileData,
      required String mimeType,
      required String path,
      required String imageName});

  /// Teknik çizim PDF'ini (föy) API'de ürün görsellerine çevirir; hiçbir şey
  /// kaydedilmez. Sırayla: yalnız ürün çizimi (kapak), föyün tamamı.
  Future<List<ImageModel>> convertDrawingPdf(
      {required Uint8List fileData, required String fileName});

  /// Fetch images by media category and load count
  Future<List<ImageModel>> fetchImages(
      MediaCategory mediaCategory, int loadCount);

  /// Load more images from database with pagination
  Future<List<ImageModel>> loadMoreImages(
      MediaCategory mediaCategory, int loadCount, DateTime lastFetchedDate);

  /// Fetch all images from storage
  Future<List<ImageModel>> fetchAllImages();

  /// Delete file from storage and database
  Future<void> deleteImage(ImageModel image);

  Future<List<ImageModel>> fetchImagesFromDatabase(
      MediaCategory mediaCategory, int loadCount);
  Future<List<ImageModel>> loadMoreImagesFromDatabase(
      MediaCategory mediaCategory, int loadCount, DateTime lastFetchedDate);
  Future<ImageModel> uploadImageFileInStorage(
      {required Uint8List fileData,
      required String mimeType,
      required String path,
      required String imageName});
  Future<void> deleteFileFromStorage(ImageModel image);
}
