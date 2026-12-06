import 'dart:io';

import 'package:qr/qr.dart';

void main(List<String> args) {
  final url = args.single;
  final image = QrImage(
    QrCode.fromData(data: url, errorCorrectLevel: QrErrorCorrectLevel.M),
  );
  final size = image.moduleCount + 8;
  final path = StringBuffer();
  for (var row = 0; row < image.moduleCount; row++) {
    for (var column = 0; column < image.moduleCount; column++) {
      if (image.isDark(row, column)) {
        path.write('M${column + 4},${row + 4}h1v1h-1z');
      }
    }
  }
  // Дөрвөн нүдний цагаан хүрээ утасны камерт QR-ийг танихад хэрэгтэй.
  File('.dart_tool/phone-qr.svg')
    ..createSync(recursive: true)
    ..writeAsStringSync(
      '<svg xmlns="http://www.w3.org/2000/svg" width="480" height="480" '
      'viewBox="0 0 $size $size" shape-rendering="crispEdges">'
      '<rect width="$size" height="$size" fill="white"/>'
      '<path d="$path" fill="black"/></svg>',
    );
}
