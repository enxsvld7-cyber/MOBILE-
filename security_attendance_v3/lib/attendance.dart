import 'dart:math' as math;

import 'package:intl/intl.dart';

const shifts = [
  'Өглөө • 08:00–16:00',
  'Орой • 16:00–00:00',
  'Шөнө • 00:00–08:00',
];
final _decimal = NumberFormat('#,##0.##', 'en_US');
final _integer = NumberFormat('#,##0', 'en_US');
String fmt(num value) => _decimal.format(value);
String money(num value) => '${_integer.format(value.round())} ₮';
String dayKey(DateTime date) => DateFormat('yyyy-MM-dd', 'en_US').format(date);
String monthKey(DateTime date) => dayKey(date).substring(0, 7);

class Worker {
  const Worker(this.id, this.name, this.rate, this.shift);

  factory Worker.fromJson(Map<String, dynamic> json) => Worker(
    json['id'] as String,
    json['name'] as String,
    json['rate'] as num,
    json['shift'] as int,
  );

  final String id;
  final String name;
  final num rate;
  final int shift;

  Map<String, Object> toJson() => {
    'id': id,
    'name': name,
    'rate': rate,
    'shift': shift,
  };
}

class Attendance {
  const Attendance(
    this.id,
    this.date,
    this.present,
    this.start,
    this.end,
    this.pause,
  );

  factory Attendance.fromJson(Map<String, dynamic> json) => Attendance(
    json['id'] as String,
    json['date'] as String,
    json['status'] == 'present',
    json['start'] as String,
    json['end'] as String,
    json['break'] as int,
  );

  final String id;
  final String date;
  final bool present;
  final String start;
  final String end;
  final int pause;

  static int? minutes(String text) {
    if (!RegExp(r'^([01]\d|2[0-3]):[0-5]\d$').hasMatch(text)) return null;
    return int.parse(text.substring(0, 2)) * 60 + int.parse(text.substring(3));
  }

  int get elapsed {
    final from = minutes(start);
    final to = minutes(end);
    if (from == null || to == null) return 0;
    // Явсан цаг бага бол ээлж шөнө дамнасан тул 24 цагийг нэмж бодно.
    return (to - from + 1440) % 1440;
  }

  double get hours => present ? math.max(0, elapsed - pause) / 60 : 0;

  Map<String, Object> toJson() => {
    'id': id,
    'date': date,
    'status': present ? 'present' : 'absent',
    'start': start,
    'end': end,
    'break': pause,
  };
}

class MonthlyTotals {
  const MonthlyTotals(this.days, this.absent, this.normal, this.overtime);
  final int days;
  final int absent;
  final double normal;
  final double overtime;

  double get hours => normal + overtime;
  double basePay(num rate) => normal * rate;
  // Илүү цагийн үнэлгээ нь үндсэн цагийн үнэлгээний 1.5 дахин их.
  double overtimePay(num rate) => overtime * rate * 1.5;
  double pay(num rate) => basePay(rate) + overtimePay(rate);
}

class AttendanceData {
  const AttendanceData(this.workers, this.records);

  factory AttendanceData.initial() => const AttendanceData([
    Worker('A001', 'Б.Батмөнх', 6000, 0),
    Worker('A002', 'Г.Тэмүүжин', 6500, 1),
  ], []);

  factory AttendanceData.fromJson(Map<String, dynamic> json) => AttendanceData(
    (json['workers'] as List)
        .map((value) => Worker.fromJson(value as Map<String, dynamic>))
        .toList(),
    (json['records'] as List)
        .map((value) => Attendance.fromJson(value as Map<String, dynamic>))
        .toList(),
  );

  final List<Worker> workers;
  final List<Attendance> records;

  Map<String, Object> toJson() => {'workers': workers, 'records': records};

  // Нэг ажилтан нэг өдөр нэг ирцтэй. Дахин хадгалахад өмнөх мөр солигдоно.
  AttendanceData changeRecord(String id, String date, [Attendance? entry]) =>
      AttendanceData(workers, [
        ...records.where((r) => r.id != id || r.date != date),
        if (entry != null) entry,
      ]);

  Iterable<Attendance> inMonth(String month) =>
      records.where((r) => r.date.startsWith(month));

  MonthlyTotals totals(String id, String month) {
    final daily = <String, double>{};
    var absent = 0;
    for (final r in inMonth(month).where((r) => r.id == id)) {
      if (!r.present) {
        absent++;
      } else if (r.end.isNotEmpty) {
        daily.update(
          r.date,
          (hours) => hours + r.hours,
          ifAbsent: () => r.hours,
        );
      }
    }
    var normal = 0.0;
    var overtime = 0.0;
    // Найман цагийн босгыг сарын дүн дээр биш, өдөр бүр дээр тусад нь хэрэглэнэ.
    for (final hours in daily.values) {
      normal += math.min(hours, 8);
      overtime += math.max(hours - 8, 0);
    }
    return MonthlyTotals(daily.length, absent, normal, overtime);
  }

  String nameFor(String id) {
    for (final worker in workers) {
      if (worker.id == id) return worker.name;
    }
    return id;
  }

  String csv(String month) {
    final rows = [
      ['Ажилтан', 'Огноо', 'Төлөв', 'Ирсэн', 'Явсан', 'Завсарлага', 'Цаг'],
      for (final r in inMonth(month))
        [
          nameFor(r.id),
          r.date,
          r.present ? 'Ирсэн' : 'Тасалсан',
          r.start,
          r.end,
          r.pause,
          r.hours.toString().replaceFirst(RegExp(r'\.0$'), ''),
        ],
    ];
    // CSV доторх хашилтыг давхар бичиж нэг нүдэнд зөв хадгална.
    return rows
        .map(
          (row) => row
              .map((value) => '"${value.toString().replaceAll('"', '""')}"')
              .join(','),
        )
        .join('\n');
  }
}
