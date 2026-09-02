# What has been changed

divide into two so that I can replace the firebase with my api. one abstract one firebase only. do not change the actual logic.

Get.find<AuthenticationRepository>()

final userRepository = Get.find<UserRepository>();

flutter run -d web-server --web-port=8080
flutter run -d chrome --web-port=8080


Get.find<ChatRepository>();

- data/abstract
base repositoyry has been divided into two:
  - base repository
  - firebase base repository
so in the future i could add api_base repository

- data/repositories
  - each repo here will be divided into two like abstract
  - List of done repos:
    - attributes
    - authentication; added it to the main.dart
    - banners
    - brand
    - campaign
    - category
    - chat
    - coupons
    - media (did not do supabase)
    - notifications
    - order
    - orders
    - products
    - recommended_products
    - reviews
    - role
    - order_stats_by_status
    - order_stats
    - retailer_order_stats
    - units
    - user


using Microsoft.AspNetCore.Mvc;
using ECommerce.Models;
using Microsoft.AspNetCore.Cors;
using Npgsql;
using System.Text.Json;

namespace ecommerce_api.Controllers
{
    [ApiController]
    [Route("api/media")]
    [EnableCors("AllowAll")]
    public class MediaController : ControllerBase
    {
        private readonly ILogger<MediaController> _logger;
        private readonly string _connectionString;
        private readonly IWebHostEnvironment _environment;

        public MediaController(
            ILogger<MediaController> logger,
            IConfiguration configuration,
            IWebHostEnvironment environment)
        {
            _logger = logger;
            _connectionString = configuration.GetConnectionString("DefaultConnection");
            _environment = environment;
        }

        /// <summary>
        /// Ürüne görsel yükle
        /// </summary>
        [HttpPost("product/{productId}/images")]
        public async Task<ActionResult<ApiResponse<ProductImageResponse>>> UploadProductImage(
            string productId,
            IFormFile file,
            [FromForm] bool setAsMain = false)
        {
            try
            {
                // Dosya validasyonu
                if (file == null || file.Length == 0)
                {
                    return BadRequest(new ApiResponse<ProductImageResponse>
                    {
                        Success = false,
                        Message = "No file uploaded"
                    });
                }

                // Dosya tipi kontrolü
                var allowedExtensions = new[] { ".jpg", ".jpeg", ".png", ".webp", ".gif" };
                var extension = Path.GetExtension(file.FileName).ToLowerInvariant();
                if (!allowedExtensions.Contains(extension))
                {
                    return BadRequest(new ApiResponse<ProductImageResponse>
                    {
                        Success = false,
                        Message = "Invalid file type. Allowed: jpg, jpeg, png, webp, gif"
                    });
                }

                // Dosya boyutu kontrolü (5MB)
                if (file.Length > 5 * 1024 * 1024)
                {
                    return BadRequest(new ApiResponse<ProductImageResponse>
                    {
                        Success = false,
                        Message = "File size exceeds 5MB limit"
                    });
                }

                using (var connection = new NpgsqlConnection(_connectionString))
                {
                    await connection.OpenAsync();

                    // Ürün var mı kontrol et
                    Product? product = null;
                    using (var cmd = new NpgsqlCommand(
                        "SELECT productid, erpproductid, mainimage, images FROM products WHERE productid = @ProductId",
                        connection))
                    {
                        cmd.Parameters.AddWithValue("ProductId", productId);
                        using (var reader = await cmd.ExecuteReaderAsync())
                        {
                            if (await reader.ReadAsync())
                            {
                                product = new Product
                                {
                                    ProductId = reader.GetString(0),
                                    ErpProductId = reader.IsDBNull(1) ? null : reader.GetString(1),
                                    MainImage = reader.IsDBNull(2) ? null : reader.GetString(2),
                                    Images = reader.IsDBNull(3) ? null : reader.GetString(3)
                                };
                            }
                        }
                    }

                    if (product == null)
                    {
                        return NotFound(new ApiResponse<ProductImageResponse>
                        {
                            Success = false,
                            Message = $"Product with ID '{productId}' not found"
                        });
                    }

                    // Klasör oluştur: wwwroot/images/{productId}/
                    var productFolder = Path.Combine(_environment.WebRootPath, "images", productId);
                    Directory.CreateDirectory(productFolder);

                    // Mevcut görselleri parse et
                    var imageList = string.IsNullOrEmpty(product.Images)
                        ? new List<string>()
                        : JsonSerializer.Deserialize<List<string>>(product.Images) ?? new List<string>();

                    // Yeni dosya adı: {index}.{extension}
                    var imageIndex = imageList.Count + 1;
                    var fileName = $"{imageIndex}{extension}";
                    var filePath = Path.Combine(productFolder, fileName);

                    // Dosyayı kaydet
                    using (var stream = new FileStream(filePath, FileMode.Create))
                    {
                        await file.CopyToAsync(stream);
                    }

                    // URL oluştur
                    var imageUrl = $"{Request.Scheme}://{Request.Host}/images/{productId}/{fileName}";
                    imageList.Add(imageUrl);

                    // Ana görsel olarak ayarla veya ilk görsel ise otomatik ayarla
                    var mainImage = product.MainImage;
                    if (setAsMain || string.IsNullOrEmpty(mainImage))
                    {
                        mainImage = imageUrl;
                    }

                    // Database'i güncelle
                    using (var cmd = new NpgsqlCommand(@"
                        UPDATE products 
                        SET mainimage = @MainImage,
                            images = @Images,
                            updatedat = @UpdatedAt
                        WHERE productid = @ProductId",
                        connection))
                    {
                        cmd.Parameters.AddWithValue("MainImage", (object)mainImage ?? DBNull.Value);
                        cmd.Parameters.AddWithValue("Images", JsonSerializer.Serialize(imageList));
                        cmd.Parameters.AddWithValue("UpdatedAt", DateTime.UtcNow);
                        cmd.Parameters.AddWithValue("ProductId", productId);

                        await cmd.ExecuteNonQueryAsync();
                    }

                    _logger.LogInformation("Image uploaded for product {ProductId}: {ImageUrl}", productId, imageUrl);

                    return Ok(new ApiResponse<ProductImageResponse>
                    {
                        Success = true,
                        Message = "Image uploaded successfully",
                        Data = new ProductImageResponse
                        {
                            ProductId = productId,
                            ImageUrl = imageUrl,
                            IsMainImage = imageUrl == mainImage,
                            TotalImages = imageList.Count,
                            AllImages = imageList
                        }
                    });
                }
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error uploading image for product {ProductId}", productId);
                return StatusCode(500, new ApiResponse<ProductImageResponse>
                {
                    Success = false,
                    Message = $"Error uploading image: {ex.Message}"
                });
            }
        }

        /// <summary>
        /// Ürün görsellerini yeniden sırala
        /// </summary>
        [HttpPut("product/{productId}/images/reorder")]
        public async Task<ActionResult<ApiResponse<List<string>>>> ReorderProductImages(
            string productId,
            [FromBody] List<string> orderedImageUrls)
        {
            try
            {
                using (var connection = new NpgsqlConnection(_connectionString))
                {
                    await connection.OpenAsync();

                    // Ürün kontrolü ve mevcut görselleri al
                    string? currentImages = null;
                    using (var cmd = new NpgsqlCommand(
                        "SELECT images FROM products WHERE productid = @ProductId",
                        connection))
                    {
                        cmd.Parameters.AddWithValue("ProductId", productId);
                        currentImages = await cmd.ExecuteScalarAsync() as string;
                    }

                    if (currentImages == null)
                    {
                        return NotFound(new ApiResponse<List<string>>
                        {
                            Success = false,
                            Message = $"Product with ID '{productId}' not found"
                        });
                    }

                    // Validasyon: Gönderilen URL'ler mevcut URL'lerle eşleşiyor mu?
                    var existingImages = JsonSerializer.Deserialize<List<string>>(currentImages) ?? new List<string>();
                    if (!orderedImageUrls.All(url => existingImages.Contains(url)))
                    {
                        return BadRequest(new ApiResponse<List<string>>
                        {
                            Success = false,
                            Message = "Some image URLs do not belong to this product"
                        });
                    }

                    // Database'i güncelle
                    using (var cmd = new NpgsqlCommand(@"
                        UPDATE products 
                        SET images = @Images,
                            updatedat = @UpdatedAt
                        WHERE productid = @ProductId",
                        connection))
                    {
                        cmd.Parameters.AddWithValue("Images", JsonSerializer.Serialize(orderedImageUrls));
                        cmd.Parameters.AddWithValue("UpdatedAt", DateTime.UtcNow);
                        cmd.Parameters.AddWithValue("ProductId", productId);

                        await cmd.ExecuteNonQueryAsync();
                    }

                    return Ok(new ApiResponse<List<string>>
                    {
                        Success = true,
                        Message = "Images reordered successfully",
                        Data = orderedImageUrls
                    });
                }
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error reordering images for product {ProductId}", productId);
                return StatusCode(500, new ApiResponse<List<string>>
                {
                    Success = false,
                    Message = $"Error reordering images: {ex.Message}"
                });
            }
        }

        /// <summary>
        /// Ürün görselini sil
        /// </summary>
        [HttpDelete("product/{productId}/images")]
        public async Task<ActionResult<ApiResponse<object>>> DeleteProductImage(
            string productId,
            [FromQuery] string imageUrl)
        {
            try
            {
                if (string.IsNullOrEmpty(imageUrl))
                {
                    return BadRequest(new ApiResponse<object>
                    {
                        Success = false,
                        Message = "Image URL is required"
                    });
                }

                using (var connection = new NpgsqlConnection(_connectionString))
                {
                    await connection.OpenAsync();

                    // Ürün bilgilerini al
                    Product? product = null;
                    using (var cmd = new NpgsqlCommand(
                        "SELECT productid, mainimage, images FROM products WHERE productid = @ProductId",
                        connection))
                    {
                        cmd.Parameters.AddWithValue("ProductId", productId);
                        using (var reader = await cmd.ExecuteReaderAsync())
                        {
                            if (await reader.ReadAsync())
                            {
                                product = new Product
                                {
                                    ProductId = reader.GetString(0),
                                    MainImage = reader.IsDBNull(1) ? null : reader.GetString(1),
                                    Images = reader.IsDBNull(2) ? null : reader.GetString(2)
                                };
                            }
                        }
                    }

                    if (product == null)
                    {
                        return NotFound(new ApiResponse<object>
                        {
                            Success = false,
                            Message = $"Product with ID '{productId}' not found"
                        });
                    }

                    // Mevcut görselleri parse et
                    var imageList = string.IsNullOrEmpty(product.Images)
                        ? new List<string>()
                        : JsonSerializer.Deserialize<List<string>>(product.Images) ?? new List<string>();

                    if (!imageList.Contains(imageUrl))
                    {
                        return NotFound(new ApiResponse<object>
                        {
                            Success = false,
                            Message = "Image not found in product images"
                        });
                    }

                    // Görseli listeden çıkar
                    imageList.Remove(imageUrl);

                    // Fiziksel dosyayı sil
                    var fileName = Path.GetFileName(imageUrl);
                    var filePath = Path.Combine(_environment.WebRootPath, "images", productId, fileName);
                    if (System.IO.File.Exists(filePath))
                    {
                        System.IO.File.Delete(filePath);
                    }

                    // Ana görsel siliniyorsa, yeni ana görsel ata
                    var newMainImage = product.MainImage;
                    if (product.MainImage == imageUrl)
                    {
                        newMainImage = imageList.FirstOrDefault();
                    }

                    // Database'i güncelle
                    using (var cmd = new NpgsqlCommand(@"
                        UPDATE products 
                        SET mainimage = @MainImage,
                            images = @Images,
                            updatedat = @UpdatedAt
                        WHERE productid = @ProductId",
                        connection))
                    {
                        cmd.Parameters.AddWithValue("MainImage", (object)newMainImage ?? DBNull.Value);
                        cmd.Parameters.AddWithValue("Images", imageList.Count > 0
                            ? JsonSerializer.Serialize(imageList)
                            : DBNull.Value);
                        cmd.Parameters.AddWithValue("UpdatedAt", DateTime.UtcNow);
                        cmd.Parameters.AddWithValue("ProductId", productId);

                        await cmd.ExecuteNonQueryAsync();
                    }

                    _logger.LogInformation("Image deleted for product {ProductId}: {ImageUrl}", productId, imageUrl);

                    return Ok(new ApiResponse<object>
                    {
                        Success = true,
                        Message = "Image deleted successfully"
                    });
                }
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error deleting image for product {ProductId}", productId);
                return StatusCode(500, new ApiResponse<object>
                {
                    Success = false,
                    Message = $"Error deleting image: {ex.Message}"
                });
            }
        }

        /// <summary>
        /// Ana görseli değiştir
        /// </summary>
        [HttpPut("product/{productId}/images/set-main")]
        public async Task<ActionResult<ApiResponse<object>>> SetMainImage(
            string productId,
            [FromBody] SetMainImageRequest request)
        {
            try
            {
                using (var connection = new NpgsqlConnection(_connectionString))
                {
                    await connection.OpenAsync();

                    // Ürün ve görsel kontrolü
                    string? images = null;
                    using (var cmd = new NpgsqlCommand(
                        "SELECT images FROM products WHERE productid = @ProductId",
                        connection))
                    {
                        cmd.Parameters.AddWithValue("ProductId", productId);
                        images = await cmd.ExecuteScalarAsync() as string;
                    }

                    if (images == null)
                    {
                        return NotFound(new ApiResponse<object>
                        {
                            Success = false,
                            Message = $"Product with ID '{productId}' not found"
                        });
                    }

                    var imageList = JsonSerializer.Deserialize<List<string>>(images) ?? new List<string>();
                    if (!imageList.Contains(request.ImageUrl))
                    {
                        return BadRequest(new ApiResponse<object>
                        {
                            Success = false,
                            Message = "Image URL does not belong to this product"
                        });
                    }

                    // Ana görseli güncelle
                    using (var cmd = new NpgsqlCommand(@"
                        UPDATE products 
                        SET mainimage = @MainImage,
                            updatedat = @UpdatedAt
                        WHERE productid = @ProductId",
                        connection))
                    {
                        cmd.Parameters.AddWithValue("MainImage", request.ImageUrl);
                        cmd.Parameters.AddWithValue("UpdatedAt", DateTime.UtcNow);
                        cmd.Parameters.AddWithValue("ProductId", productId);

                        await cmd.ExecuteNonQueryAsync();
                    }

                    return Ok(new ApiResponse<object>
                    {
                        Success = true,
                        Message = "Main image updated successfully"
                    });
                }
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error setting main image for product {ProductId}", productId);
                return StatusCode(500, new ApiResponse<object>
                {
                    Success = false,
                    Message = $"Error setting main image: {ex.Message}"
                });
            }
        }

    }
}