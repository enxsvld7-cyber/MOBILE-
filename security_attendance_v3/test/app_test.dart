import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:security_attendance_v3/main.dart';
import 'package:security_attendance_v3/device_native.dart';

void main() {
  testWidgets(
    'Ирц хадгалах, хоёр аргаар цалин бодох, дахин нээж тайлан экспортлох',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(440, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      String? stored;
      Map<dynamic, dynamic>? exported;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(native, (call) async {
        switch (call.method) {
          case 'load':
            return stored;
          case 'save':
            stored = call.arguments as String;
            return null;
          case 'export':
            exported = call.arguments as Map<dynamic, dynamic>;
            return true;
        }
        throw StateError(call.method);
      });
      addTearDown(() => messenger.setMockMethodCallHandler(native, null));

      Future<void> tap(String label) async {
        final item = find.text(label).last;
        await tester.ensureVisible(item);
        await tester.tap(item);
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(const SecurityApp());
      await tester.pumpAndSettle();
      await tap('Нэвтрэх');
      await tap('Ирц');
      await tap('Ирц хадгалах');
      expect(stored, contains('"status":"present"'));
      await tap('Цалин тооцоо руу');
      await tap('Цалин бодох');
      expect(find.text('48,000 ₮'), findsExactly(2));
      await tap('Тоогоор оруулах');
      await tester.enterText(find.byType(TextField).at(0), '2');
      await tester.enterText(find.byType(TextField).at(2), '2');
      await tap('Цалин бодох');
      expect(find.text('114,000 ₮'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const SecurityApp());
      await tester.pumpAndSettle();
      await tap('Нэвтрэх');
      await tap('Тайлан');
      await tap('CSV тайлан гаргах');
      expect(exported?['name'], startsWith('attendance-'));
      expect(exported?['text'], contains('"08:00","17:00","60","8"'));

      await tap('Ажилчид');
      await tap('+ Ажилтан нэмэх');
      for (final (index, value) in [
        (0, 'A003'),
        (1, 'Д.Анужин'),
        (2, '7000'),
      ]) {
        final field = find.byType(TextField).at(index);
        await tester.ensureVisible(field);
        await tester.enterText(field, value);
      }
      await tap('Хадгалах');
      expect(stored, contains('"id":"A003","name":"Д.Анужин","rate":7000'));
      await tap('Нүүр');
      await tap('Ээлжийн хуваарь');
      await tap('Шөнө • 00:00–08:00');
      expect(
        stored,
        contains('"id":"A003","name":"Д.Анужин","rate":7000,"shift":2'),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
