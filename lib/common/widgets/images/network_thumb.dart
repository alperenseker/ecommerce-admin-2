import 'package:cached_network_image/cached_network_image.dart';
import 'package:cached_network_image_platform_interface/cached_network_image_platform_interface.dart'
    show ImageRenderMethodForWeb;
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:t_utils/t_utils.dart';

import 'averaged_resize_image.dart';

/// Ürün küçük resimleri için ağ görseli.
///
/// TImage'ten farkı: görselin bellekte yalnız küçültülmüş hâlini tutar ve
/// web'de HttpGet yöntemini kullanır. Orijinal dosyalar 3000px+ olduğundan
/// tam boy decode, CanvasKit'te bellek baskısı altında sessizce başarısız
/// olup hata ikonu basıyordu. Hata durumunda konsola URL + neden yazar.
class TNetworkThumb extends StatelessWidget {
  const TNetworkThumb({
    super.key,
    required this.url,
    this.width = 56,
    this.height = 56,
    this.borderRadius = 8,
    this.padding = 8,
    this.backgroundColor,
    this.fit = BoxFit.contain,
  });

  final String url;
  final double width;
  final double height;
  final double borderRadius;
  final double padding;
  final Color? backgroundColor;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    // Retina ekranlar için ekran boyutunun 2 katında decode et;
    // 3000px orijinale kıyasla bellek kullanımı ~%99 azalır.
    final decodeWidth = (width * 2).round();

    return Container(
      width: width,
      height: height,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Image(
          image: AveragedResizeImage(
            CachedNetworkImageProvider(
              url,
              imageRenderMethodForWeb: ImageRenderMethodForWeb.HttpGet,
            ),
            width: decodeWidth,
          ),
          fit: fit,
          frameBuilder: (context, child, frame, _) => frame == null
              ? TShimmer(width: width, height: height, radius: borderRadius)
              : child,
          errorBuilder: (context, error, _) {
            debugPrint('TNetworkThumb yüklenemedi: $url — $error');
            return const Icon(Iconsax.image5, color: Colors.red);
          },
        ),
      ),
    );
  }
}
