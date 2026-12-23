import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Küçültürken pikselleri ortalayan [ResizeImage].
///
/// Web motorunun hazır küçültmesi (memCacheWidth) aradaki pikselleri atlar;
/// teknik çizimlerde ince çizgiler siliniyor, ürün yarım görünüyordu.
class AveragedResizeImage extends ResizeImage {
  const AveragedResizeImage(super.imageProvider, {super.width});

  @override
  ImageStreamCompleter loadImage(
    ResizeImageKey key,
    ImageDecoderCallback decode,
  ) {
    return super.loadImage(
      key,
      (buffer, {getTargetSize}) async =>
          _AveragedCodec(await decode(buffer), getTargetSize!),
    );
  }
}

class _AveragedCodec implements ui.Codec {
  _AveragedCodec(this._source, this._targetSize);

  final ui.Codec _source;
  final ui.TargetImageSizeCallback _targetSize;

  @override
  int get frameCount => _source.frameCount;

  @override
  int get repetitionCount => _source.repetitionCount;

  /// Föy PDF'inden üretilen görselin boyu (API: DrawingPdfConverter).
  static const _drawingWidth = 1600;

  /// Her adımda en çok yarıya iner: iki kat küçültmede doğrusal süzgeç bütün
  /// pikselleri okur, daha büyük adımda okumaz. Çizimden büyük fotoğraflar tek
  /// adımda iner: çizgi derdi yok, adım adım küçültmek listeyi yavaşlatıyor.
  @override
  Future<ui.FrameInfo> getNextFrame() async {
    final frame = await _source.getNextFrame();
    var image = frame.image;
    final ratio = image.height / image.width;
    final target = _targetSize(image.width, image.height).width!;
    while (image.width > target) {
      final width = image.width > _drawingWidth
          ? target
          : math.max(target, (image.width / 2).ceil());
      final smaller = _draw(image, width, (width * ratio).ceil());
      image.dispose();
      image = smaller;
    }
    return _AveragedFrame(frame.duration, image);
  }

  ui.Image _draw(ui.Image image, int width, int height) {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      Offset.zero & Size(width.toDouble(), height.toDouble()),
      Paint()..filterQuality = FilterQuality.low,
    );
    final picture = recorder.endRecording();
    final result = picture.toImageSync(width, height);
    picture.dispose();
    return result;
  }

  @override
  void dispose() => _source.dispose();
}

class _AveragedFrame implements ui.FrameInfo {
  _AveragedFrame(this.duration, this.image);

  @override
  final Duration duration;

  @override
  final ui.Image image;
}
