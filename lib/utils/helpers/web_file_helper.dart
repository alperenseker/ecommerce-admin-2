import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Tarayıcıdan dosya indirme ve seçme.
///
/// Panel yalnız web'de çalışıyor (`flutter build web`, `--base-href /admin/`),
/// bu yüzden doğrudan `package:web` kullanılıyor — oturum değiştirme akışı da
/// aynı yolu izliyor.
class TWebFile {
  TWebFile._();

  /// Seçilen dosyanın içeriği ve adı.
  static const String xlsxMime =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  /// Baytları kullanıcıya dosya olarak indirtir.
  static void download(Uint8List bytes, String fileName, {String? mimeType}) {
    final blob = web.Blob(
      <JSAny>[bytes.toJS].toJS,
      web.BlobPropertyBag(type: mimeType ?? 'application/octet-stream'),
    );

    final url = web.URL.createObjectURL(blob);
    final anchor = web.document.createElement('a') as web.HTMLAnchorElement
      ..href = url
      ..download = fileName
      ..style.display = 'none';

    web.document.body?.appendChild(anchor);
    anchor.click();
    anchor.remove();

    // Blob'u serbest bırak; yoksa sekme kapanana kadar bellekte kalır.
    web.URL.revokeObjectURL(url);
  }

  /// Dosya seçtirir. Kullanıcı vazgeçerse `null` döner.
  ///
  /// Vazgeçme tarayıcıda olay üretmiyor; bu yüzden pencereye odak döndüğünde
  /// bir süre içinde `change` gelmezse iptal sayılıyor. Aksi hâlde çağıran
  /// sonsuza kadar bekler ve arayüz "yükleniyor"da kilitlenirdi.
  static Future<TPickedFile?> pick({String accept = '.xlsx'}) {
    final completer = Completer<TPickedFile?>();

    final input = web.document.createElement('input') as web.HTMLInputElement
      ..type = 'file'
      ..accept = accept
      ..style.display = 'none';

    void finish(TPickedFile? value) {
      if (!completer.isCompleted) completer.complete(value);
    }

    input.onchange = ((web.Event _) {
      final files = input.files;
      if (files == null || files.length == 0) {
        finish(null);
        return;
      }

      final file = files.item(0)!;
      final reader = web.FileReader();

      reader.onload = ((web.Event _) {
        final buffer = reader.result as JSArrayBuffer?;
        if (buffer == null) {
          finish(null);
          return;
        }
        finish(TPickedFile(buffer.toDart.asUint8List(), file.name));
      }).toJS;

      reader.onerror = ((web.Event _) => finish(null)).toJS;

      reader.readAsArrayBuffer(file);
    }).toJS;

    // Odak geri geldiğinde hâlâ bir dosya gelmediyse iptal edilmiş sayılır.
    // `change` olayı odaktan sonra tetiklendiği için kısa bir pay bırakılıyor.
    web.EventListener? onFocus;
    onFocus = ((web.Event _) {
      Timer(const Duration(milliseconds: 800), () {
        if (input.files == null || input.files!.length == 0) finish(null);
      });
      if (onFocus != null) web.window.removeEventListener('focus', onFocus);
    }).toJS;
    web.window.addEventListener('focus', onFocus);

    web.document.body?.appendChild(input);
    input.click();

    // Kapanış bir kapamayla sarılı: interop üyelerinin tear-off'u derlenmiyor.
    return completer.future.whenComplete(() => input.remove());
  }
}

class TPickedFile {
  const TPickedFile(this.bytes, this.name);

  final Uint8List bytes;
  final String name;
}
