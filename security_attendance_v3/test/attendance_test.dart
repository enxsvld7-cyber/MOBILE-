import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:security_attendance_v3/attendance.dart';

void main() {
  test('Шөнө дамнасан ээлж эхэлсэн өдрийн сард орно', () {
    const overnight = Attendance(
      'A001',
      '2026-11-30',
      true,
      '20:00',
      '07:00',
      60,
    );
    final data = AttendanceData.initial().changeRecord(
      overnight.id,
      overnight.date,
      overnight,
    );

    expect(overnight.hours, 10);
    expect(data.totals('A001', '2026-12').days, 0);
    final total = data.totals('A001', '2026-11');
    expect(total.days, 1);
    expect(total.normal, 8);
    expect(total.overtime, 2);
    expect(total.pay(6000), 66000);
  });

  test('Ирцийг солих, устгах ба JSON-с сэргээх', () {
    const date = '2026-12-06';
    final initial = AttendanceData.initial();
    final updated = initial
        .changeRecord(
          'A001',
          date,
          const Attendance('A001', date, true, '08:00', '17:00', 60),
        )
        .changeRecord(
          'A001',
          date,
          const Attendance('A001', date, false, '', '', 0),
        );
    final restored = AttendanceData.fromJson(jsonDecode(jsonEncode(updated)));
    expect(restored.records, hasLength(1));
    expect(restored.totals('A001', '2026-12').absent, 1);
    expect(restored.totals('A001', '2026-12').days, 0);
    expect(
      restored.csv('2026-12'),
      contains('"Б.Батмөнх","2026-12-06","Тасалсан","","","0","0"'),
    );
    expect(restored.changeRecord('A001', date).records, isEmpty);
  });

  test('Богино өдрийн цаг урт өдрийн илүү цагийг бууруулахгүй', () {
    final data = AttendanceData.initial()
        .changeRecord(
          'A001',
          '2026-12-01',
          const Attendance('A001', '2026-12-01', true, '08:00', '12:00', 0),
        )
        .changeRecord(
          'A001',
          '2026-12-02',
          const Attendance('A001', '2026-12-02', true, '07:00', '19:00', 0),
        );
    final total = data.totals('A001', '2026-12');
    expect(total.normal, 12);
    expect(total.overtime, 4);
  });
}
