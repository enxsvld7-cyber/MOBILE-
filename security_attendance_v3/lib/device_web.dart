import 'dart:js_interop';

import 'package:web/web.dart' as web;

const _key = 'security_v3';

// Веб хувилбарын өгөгдөл тухайн төхөөрөмжийн браузер дээр хадгалагдана.
Future<String?> loadData() async => web.window.localStorage.getItem(_key);
Future<void> saveData(String data) async =>
    web.window.localStorage.setItem(_key, data);

Future<bool?> saveCsv(String name, String text) async {
  final blob = web.Blob(
    [text.toJS].toJS,
    web.BlobPropertyBag(type: 'text/csv;charset=utf-8'),
  );
  final url = web.URL.createObjectURL(blob);
  final link = web.HTMLAnchorElement()
    ..href = url
    ..download = name;
  web.document.body?.appendChild(link);
  link.click();
  link.remove();
  // Файлыг татаж эхлэх хугацааг өгөөд түр URL-ийг чөлөөлнө.
  Future<void>.delayed(
    const Duration(seconds: 1),
    () => web.URL.revokeObjectURL(url),
  );
  return true;
}
