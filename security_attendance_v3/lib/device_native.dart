import 'package:flutter/services.dart';

const native = MethodChannel('security_attendance_v3/device');

Future<String?> loadData() => native.invokeMethod<String>('load');
Future<void> saveData(String data) => native.invokeMethod<void>('save', data);
Future<bool?> saveCsv(String name, String text) =>
    native.invokeMethod<bool>('export', {'name': name, 'text': text});
