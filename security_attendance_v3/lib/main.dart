import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'attendance.dart';
import 'device_native.dart'
    if (dart.library.js_interop) 'device_web.dart'
    as device;

const navy = Color(0xff102847);
const yellow = Color(0xffffca0a);
const muted = Color(0xff596b81);
const border = Color(0xffdce4ee);
const paleBlue = Color(0xffe5edf7);
const red = Color(0xffa41c1c);
const paleRed = Color(0xfffbe5e5);
const company = 'Хамгаалалтын компанийн апп';

void main() => runApp(const SecurityApp());

class SecurityApp extends StatelessWidget {
  const SecurityApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: company,
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: navy, primary: navy),
      scaffoldBackgroundColor: const Color(0xffe8edf5),
      textTheme: ThemeData.light().textTheme.apply(
        bodyColor: navy,
        displayColor: navy,
      ),
    ),
    locale: const Locale('mn'),
    supportedLocales: const [Locale('mn'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: const Desk(),
  );
}

enum Screen {
  login('', ''),
  home('Нүүр', '⌂'),
  attendance('Ирц бүртгэл', '✓'),
  workers('Ажилчид', '♟'),
  salary('Цалин тооцоо', '₮'),
  report('Тайлан', '▥'),
  shift('Ээлжийн хуваарь', '▦'),
  profile('Профайл', '○');

  const Screen(this.title, this.symbol);
  final String title;
  final String symbol;
}

class Desk extends StatefulWidget {
  const Desk({super.key});

  @override
  State<Desk> createState() => _DeskState();
}

class _DeskState extends State<Desk> {
  static const navigation = [
    Screen.home,
    Screen.attendance,
    Screen.workers,
    Screen.salary,
    Screen.report,
  ];
  var screen = Screen.login;
  var data = AttendanceData.initial();
  var selected = 'A001';
  var day = DateTime.now();
  var month = DateTime.now();
  var loading = true;
  var loadFailed = false;
  var saving = false;
  var exporting = false;
  var absent = false;
  var manual = false;
  var editing = false;
  String? editedId;
  String? csv;
  String notice = '';
  bool success = false;
  MonthlyTotals? result;
  num resultRate = 0;
  String rateDraft = '';

  final user = TextEditingController(text: 'admin');
  final password = TextEditingController(text: '1234');
  final start = TextEditingController();
  final end = TextEditingController();
  final pause = TextEditingController();
  final employeeId = TextEditingController();
  final employeeName = TextEditingController();
  final employeeRate = TextEditingController();
  final days = TextEditingController();
  final normal = TextEditingController(text: '8');
  final overtime = TextEditingController(text: '0');
  final rate = TextEditingController();

  Worker get worker => data.workers.firstWhere(
    (w) => w.id == selected,
    orElse: () => data.workers.first,
  );
  String get monthId => monthKey(month);
  Attendance? get currentRecord {
    for (final entry in data.records) {
      if (entry.id == worker.id && entry.date == dayKey(day)) return entry;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    for (final controller in [
      user,
      password,
      start,
      end,
      pause,
      employeeId,
      employeeName,
      employeeRate,
      days,
      normal,
      overtime,
      rate,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  // Апп эхлэхэд төхөөрөмжийн хадгалсан JSON-оос ажилтан, ирцийг сэргээнэ.
  Future<void> load() async {
    try {
      final raw = await device.loadData();
      final loaded = raw == null
          ? AttendanceData.initial()
          : AttendanceData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      if (loaded.workers.isEmpty)
        throw const FormatException('Ажилчдын жагсаалт хоосон');
      if (!mounted) return;
      setState(() {
        data = loaded;
        selected = data.workers.first.id;
        loading = false;
        loadFailed = false;
      });
    } catch (_) {
      if (mounted)
        setState(() {
          loading = false;
          loadFailed = true;
        });
    }
  }

  // Хадгалалт амжилттай болсны дараа дэлгэцийн өгөгдлийг солино.
  Future<void> persist(AttendanceData next, VoidCallback onSaved) async {
    if (saving) return;
    setState(() => saving = true);
    try {
      await device.saveData(jsonEncode(next));
      if (!mounted) return;
      setState(() {
        data = next;
        saving = false;
        notice = '';
        onSaved();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        saving = false;
        notice = 'Мэдээлэл хадгалахад алдаа гарлаа. Дахин оролдоно уу.';
        success = false;
      });
    }
  }

  void message(String text) => setState(() {
    notice = text;
    success = false;
  });

  void go(Screen next) {
    if (saving) return;
    FocusScope.of(context).unfocus();
    setState(() {
      screen = next;
      notice = '';
      success = false;
      editing = false;
      result = null;
      csv = null;
      if (next == Screen.attendance) resetAttendance();
      if (next == Screen.salary) resetRate();
      if (next == Screen.login) {
        user.text = 'admin';
        password.text = '1234';
      }
    });
  }

  void chooseWorker(String? id) {
    if (id == null || saving) return;
    setState(() {
      selected = id;
      notice = '';
      result = null;
      rateDraft = '';
      if (screen == Screen.attendance) resetAttendance();
      if (screen == Screen.salary) resetRate();
    });
  }

  void resetRate() =>
      rate.text = rateDraft.isEmpty ? worker.rate.toString() : rateDraft;

  void resetAttendance() {
    final record = currentRecord;
    absent = record?.present == false;
    start.text = record != null && record.start.isNotEmpty
        ? record.start
        : '08:00';
    end.text = record != null && record.end.isNotEmpty ? record.end : '17:00';
    pause.text = (record?.pause ?? 60).toString();
  }

  Attendance attendanceDraft() => Attendance(
    worker.id,
    dayKey(day),
    !absent,
    absent ? '' : start.text.trim(),
    absent ? '' : end.text.trim(),
    absent
        ? 0
        : (int.tryParse(pause.text.trim().isEmpty ? '0' : pause.text.trim()) ??
              -1),
  );

  void saveAttendance() {
    final draft = attendanceDraft();
    if (draft.present &&
        (draft.elapsed == 0 ||
            draft.pause < 0 ||
            draft.pause >= draft.elapsed)) {
      message('Огноо, цаг, завсарлагаа зөв оруулна уу.');
      return;
    }
    persist(data.changeRecord(draft.id, draft.date, draft), () {
      resetAttendance();
      notice = 'Ирц амжилттай хадгалагдлаа.';
      success = true;
    });
  }

  void removeAttendance() =>
      persist(data.changeRecord(worker.id, dayKey(day)), () {
        resetAttendance();
        notice = 'Бүртгэл устгагдлаа.';
        success = true;
      });

  void openWorker([Worker? entry]) => setState(() {
    editing = true;
    editedId = entry?.id;
    employeeId.text = entry?.id ?? '';
    employeeName.text = entry?.name ?? '';
    employeeRate.text = entry?.rate.toString() ?? '';
    notice = '';
  });

  void saveWorker() {
    final id = employeeId.text.trim();
    final name = employeeName.text.trim();
    final value = num.tryParse(employeeRate.text.trim());
    final index = data.workers.indexWhere((item) => item.id == id);
    if (id.isEmpty ||
        name.isEmpty ||
        value == null ||
        !value.isFinite ||
        value <= 0 ||
        (editedId == null && index >= 0)) {
      message('Нэр, давхардаагүй код, зөв үнэлгээ оруулна уу.');
      return;
    }
    final workers = [...data.workers];
    final entry = Worker(id, name, value, index < 0 ? 0 : workers[index].shift);
    if (index < 0) {
      workers.add(entry);
    } else {
      workers[index] = entry;
    }
    persist(AttendanceData(workers, data.records), () {
      selected = id;
      rateDraft = '';
      editing = false;
    });
  }

  // Гараар оруулсан хоног, цагийг сонгосон сарын уртаар шалгана.
  // Энэ тооцооны утгууд ирцийн бүртгэлд бичигдэхгүй.
  void calculate() {
    var total = data.totals(worker.id, monthId);
    if (manual) {
      rateDraft = rate.text;
      final count = int.tryParse(days.text.trim());
      final regular = numberOrZero(normal.text);
      final extra = numberOrZero(overtime.text);
      final maxDays = DateTime(month.year, month.month + 1, 0).day;
      if (count == null ||
          count < 0 ||
          count > maxDays ||
          !regular.isFinite ||
          !extra.isFinite ||
          regular < 0 ||
          regular > 8 ||
          extra < 0 ||
          count * regular + extra > count * 24) {
        message('Хоног, үндсэн цаг, илүү цагийг зөв оруулна уу.');
        return;
      }
      total = MonthlyTotals(count, 0, count * regular, extra);
    }
    final value = num.tryParse(rate.text.trim());
    if (value == null ||
        !value.isFinite ||
        value <= 0 ||
        !total.pay(value).isFinite) {
      message('Цагийн үнэлгээг зөв оруулна уу.');
      return;
    }
    setState(() {
      result = total;
      resultRate = value;
      notice = '';
    });
  }

  double numberOrZero(String value) =>
      value.trim().isEmpty ? 0 : (double.tryParse(value.trim()) ?? double.nan);

  Future<void> chooseDay() async {
    final date = await showDatePicker(
      context: context,
      initialDate: day,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200, 12, 31),
      helpText: 'Огноо сонгох',
      cancelText: 'Болих',
      confirmText: 'Сонгох',
    );
    if (date != null && mounted) selectDay(date);
  }

  void selectDay(DateTime date) => setState(() {
    day = date;
    notice = '';
    resetAttendance();
  });

  Future<void> chooseTime(TextEditingController controller) async {
    final value = Attendance.minutes(controller.text.trim());
    final time = await showTimePicker(
      context: context,
      initialTime: value == null
          ? TimeOfDay.now()
          : TimeOfDay(hour: value ~/ 60, minute: value % 60),
      helpText: 'Цаг сонгох',
      cancelText: 'Болих',
      confirmText: 'Сонгох',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (time != null && mounted)
      setState(() => controller.text = clockText(time));
  }

  String clockText(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  Future<void> chooseMonth() async {
    var year = month.year;
    var number = month.month;
    final chosen = await showDialog<DateTime>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Тайлангийн сар'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<int>(
                initialValue: year,
                decoration: const InputDecoration(labelText: 'Он'),
                items: [
                  for (var y = 1900; y <= 2200; y++)
                    DropdownMenuItem(value: y, child: Text('$y')),
                ],
                onChanged: (value) => update(() => year = value!),
              ),
              DropdownButtonFormField<int>(
                initialValue: number,
                decoration: const InputDecoration(labelText: 'Сар'),
                items: [
                  for (var m = 1; m <= 12; m++)
                    DropdownMenuItem(value: m, child: Text('$m-р сар')),
                ],
                onChanged: (value) => update(() => number = value!),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Болих'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, DateTime(year, number)),
              child: const Text('Сонгох'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || chosen == null) return;
    setState(() {
      month = chosen;
      result = null;
      resetRate();
      notice = '';
      csv = null;
    });
  }

  Future<void> exportCsv() async {
    final period = monthId;
    final content = data.csv(period);
    setState(() {
      csv = content;
      exporting = true;
      notice = '';
    });
    try {
      // UTF-8 BOM нь Excel дээр кирилл үсгийг зөв нээхэд тусална.
      final saved = await device.saveCsv(
        'attendance-$period.csv',
        '\uFEFF$content',
      );
      if (!mounted || screen != Screen.report || period != monthId) return;
      if (saved == true)
        setState(() {
          notice = 'CSV тайлан хадгалагдлаа.';
          success = true;
        });
    } catch (_) {
      if (mounted && screen == Screen.report && period == monthId) {
        message('CSV файл хадгалахад алдаа гарлаа. Доорх тайланг хуулж болно.');
      }
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Column нь толгой ба доод цэсийг тогтоож, дунд хэсгийг тусад нь гүйлгэнэ.
    final loggedIn = !loading && !loadFailed && screen != Screen.login;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 470),
            child: ColoredBox(
              color: const Color(0xfff4f6fa),
              child: AbsorbPointer(
                absorbing: saving,
                child: Column(
                  children: [
                    if (loggedIn) top(),
                    if (saving || loading)
                      const LinearProgressIndicator(minHeight: 2),
                    Expanded(
                      child: SingleChildScrollView(
                        key: ValueKey(screen),
                        padding: loggedIn
                            ? const EdgeInsets.all(16)
                            : const EdgeInsets.fromLTRB(22, 40, 22, 24),
                        child: SizedBox(
                          width: double.infinity,
                          child: loadFailed
                              ? panel([
                                  small('Хадгалсан мэдээллийг нээж чадсангүй.'),
                                  button('Дахин унших', () {
                                    setState(() => loading = true);
                                    load();
                                  }),
                                ])
                              : loading
                              ? const SizedBox.shrink()
                              : body(),
                        ),
                      ),
                    ),
                    if (loggedIn) bottom(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget top() => Container(
    width: double.infinity,
    color: navy,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          screen.title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 21,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          company,
          style: TextStyle(color: Color(0xffc6d4e8), fontSize: 12),
        ),
      ],
    ),
  );

  Widget bottom() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: border)),
    ),
    child: Row(
      children: [
        for (final entry in navigation)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: TextButton(
                onPressed: () => go(entry),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 51),
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  backgroundColor: screen == entry
                      ? const Color(0xffe4edf9)
                      : Colors.white,
                  foregroundColor: screen == entry
                      ? navy
                      : const Color(0xff52637b),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      entry.symbol,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      switch (entry) {
                        Screen.attendance => 'Ирц',
                        Screen.salary => 'Цалин',
                        _ => entry.title,
                      },
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget body() => switch (screen) {
    Screen.login => loginPage(),
    Screen.home => homePage(),
    Screen.attendance => attendancePage(),
    Screen.workers => workersPage(),
    Screen.salary => salaryPage(),
    Screen.report => reportPage(),
    Screen.shift => shiftPage(),
    Screen.profile => profilePage(),
  };

  Widget loginPage() => Column(
    children: [
      const Text('⬟', style: TextStyle(fontSize: 52, color: Color(0xffd8a400))),
      heading(company, large: true, center: true),
      small('Ирц · Ажилласан цаг · Цалин'),
      const SizedBox(height: 14),
      panel([
        field('Нэвтрэх нэр', user),
        field('Нууц үг', password, obscure: true),
        feedback(),
        button('Нэвтрэх', () {
          if (user.text == 'admin' && password.text == '1234') {
            go(Screen.home);
          } else {
            message('Нэр эсвэл нууц үг буруу.');
          }
        }),
        const SizedBox(height: 12),
        small('Туршилтын эрх: admin / 1234'),
      ]),
    ],
  );

  Widget homePage() {
    final today = dayKey(DateTime.now());
    final todayRecords = data.records.where((r) => r.date == today);
    const shortcuts = [
      Screen.attendance,
      Screen.workers,
      Screen.shift,
      Screen.salary,
      Screen.report,
      Screen.profile,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading('Сайн байна уу!', large: true),
        panel([
          line('Нийт ажилтан', '${data.workers.length}'),
          line(
            'Өнөөдөр ирсэн',
            '${todayRecords.where((r) => r.present).length}',
          ),
          line(
            'Ирц бүртгээгүй',
            '${data.workers.length - todayRecords.length}',
            divider: false,
          ),
        ]),
        // GridView нь V3-ын хоёр баганатай товчлууруудыг үүсгэнэ.
        GridView.count(
          crossAxisCount: 2,
          mainAxisExtent: 90,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final entry in shortcuts)
              OutlinedButton(
                onPressed: () => go(entry),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      entry.symbol,
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      entry.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget attendancePage() {
    final recent = data.records.where((r) => r.id == worker.id).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final draft = attendanceDraft();
    return Column(
      children: [
        panel([
          workerField(),
          labeled(
            'Огноо',
            picker(dayKey(day), Icons.calendar_today_outlined, chooseDay),
          ),
          labeled(
            'Ирцийн төлөв',
            DropdownButtonFormField<bool>(
              key: ValueKey('status-${worker.id}-${dayKey(day)}-$absent'),
              initialValue: absent,
              decoration: decoration(),
              items: const [
                DropdownMenuItem(value: false, child: Text('Ирсэн')),
                DropdownMenuItem(value: true, child: Text('Тасалсан')),
              ],
              onChanged: (value) => setState(() => absent = value!),
            ),
          ),
          if (!absent) ...[
            Row(
              children: [
                Expanded(child: timeField('Ирсэн цаг', start)),
                const SizedBox(width: 10),
                Expanded(child: timeField('Явсан цаг', end)),
              ],
            ),
            field(
              'Завсарлага (минут)',
              pause,
              numeric: true,
              onChanged: (_) => setState(() {}),
            ),
            Row(
              children: [
                Expanded(
                  child: button(
                    'Одоо ирэх',
                    () =>
                        setState(() => start.text = clockText(TimeOfDay.now())),
                    color: paleBlue,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: button(
                    'Одоо явах',
                    () => setState(() => end.text = clockText(TimeOfDay.now())),
                    color: paleBlue,
                  ),
                ),
              ],
            ),
            hero(
              'Ажилласан цаг',
              '${fmt(draft.pause < 0 ? 0 : draft.hours)} цаг',
            ),
          ],
          feedback(),
          button('Ирц хадгалах', saveAttendance),
          if (currentRecord != null)
            button(
              'Энэ бүртгэлийг устгах',
              removeAttendance,
              color: paleRed,
              ink: red,
            ),
          button('Цалин тооцоо руу', () => go(Screen.salary), color: paleBlue),
        ]),
        panel([
          heading('Сүүлийн бүртгэлүүд'),
          if (recent.isEmpty) small('Одоогоор бүртгэл алга.'),
          for (final entry in recent.take(6))
            rowWidgets(
              Text(
                '${entry.date}\n${entry.present ? '${entry.start} – ${entry.end} · ${fmt(entry.hours)} цаг' : 'Тасалсан'}',
                style: const TextStyle(fontSize: 13),
              ),
              button(
                'Засах',
                () => selectDay(DateTime.parse(entry.date)),
                color: paleBlue,
                compact: true,
              ),
            ),
        ]),
      ],
    );
  }

  Widget workersPage() => Column(
    children: [
      panel([
        heading('Ажилчдын жагсаалт'),
        for (final entry in data.workers)
          rowWidgets(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                small('${entry.id} · ${money(entry.rate)}/цаг'),
              ],
            ),
            button(
              'Засах',
              () => openWorker(entry),
              color: paleBlue,
              compact: true,
            ),
          ),
        button('+ Ажилтан нэмэх', () => openWorker()),
      ]),
      if (editing)
        panel([
          heading(editedId == null ? 'Шинэ ажилтан' : 'Ажилтан засах'),
          field('Ажилтны код', employeeId, readOnly: editedId != null),
          field('Овог, нэр', employeeName),
          field('Нэг цагийн үнэлгээ (₮)', employeeRate, numeric: true),
          feedback(),
          button('Хадгалах', saveWorker),
          button(
            'Болих',
            () => setState(() {
              editing = false;
              notice = '';
            }),
            color: paleBlue,
          ),
        ]),
    ],
  );

  Widget salaryPage() {
    final total = data.totals(worker.id, monthId);
    final pay = result;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        panel([
          workerField(),
          monthField(),
          label('Тооцооны арга'),
          Row(
            children: [
              Expanded(
                child: button(
                  'Бүртгэсэн ирцээр',
                  () => changeMode(false),
                  color: manual ? paleBlue : navy,
                  ink: manual ? navy : Colors.white,
                  tab: true,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: button(
                  'Тоогоор оруулах',
                  () => changeMode(true),
                  color: manual ? navy : paleBlue,
                  ink: manual ? Colors.white : navy,
                  tab: true,
                ),
              ),
            ],
          ),
          if (manual) ...[
            field('Ирсэн хоног', days, numeric: true, hint: '22'),
            field('Өдөрт үндсэн ажилласан цаг', normal, numeric: true),
            field('Сарын нийт илүү цаг', overtime, numeric: true),
          ] else ...[
            line('Ирсэн хоног', '${total.days}'),
            line('Тасалсан хоног', '${total.absent}'),
            line('Үндсэн цаг', '${fmt(total.normal)} цаг'),
            line('Илүү цаг', '${fmt(total.overtime)} цаг', divider: false),
          ],
          field('Нэг цагийн үнэлгээ (₮)', rate, numeric: true),
          feedback(),
          button('Цалин бодох', calculate),
        ]),
        panel([
          heading('Цалингийн задаргаа'),
          if (pay == null) small('Тооцоолох товч дарна уу.'),
          if (pay != null) ...[
            line('Ирсэн хоног', '${pay.days}'),
            line('Үндсэн цаг', fmt(pay.normal)),
            line('Илүү цаг', fmt(pay.overtime)),
            line('Үндсэн цалин', money(pay.basePay(resultRate))),
            line(
              'Илүү цагийн цалин',
              money(pay.overtimePay(resultRate)),
              divider: false,
            ),
            hero('Нийт цалин', money(pay.pay(resultRate))),
          ],
        ]),
        small(
          'Жишээ дүрэм: өдөрт 8 цагаас давсан цагийг 1.5 дахин бодно. Татвар, НДШ ороогүй. Гараар оруулсан тооцоо нь ирцийн түүхийг өөрчлөхгүй.',
        ),
      ],
    );
  }

  void changeMode(bool value) => setState(() {
    manual = value;
    resetRate();
    result = null;
    notice = '';
  });

  Widget reportPage() {
    final history = data.inMonth(monthId).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return Column(
      children: [
        panel([
          monthField(),
          const SizedBox(height: 15),
          heading('Сарын ирцийн нэгтгэл'),
          for (final entry in data.workers) reportLine(entry),
        ]),
        panel([
          heading('Ирцийн түүх'),
          if (history.isEmpty) small('Бүртгэл алга.'),
          for (final entry in history)
            line(
              '${entry.date} · ${data.nameFor(entry.id)}',
              entry.present ? '${fmt(entry.hours)} цаг' : 'Тасалсан',
            ),
          button(
            'CSV тайлан гаргах',
            exporting ? null : exportCsv,
            color: paleBlue,
          ),
          feedback(),
          if (csv != null) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 120,
              child: SingleChildScrollView(child: SelectableText(csv!)),
            ),
          ],
        ]),
      ],
    );
  }

  Widget reportLine(Worker entry) {
    final total = data.totals(entry.id, monthId);
    return rowWidgets(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(entry.name, style: const TextStyle(fontWeight: FontWeight.bold)),
          small('Ирсэн ${total.days} · Тасалсан ${total.absent}'),
        ],
      ),
      Text(
        '${fmt(total.hours)} цаг\n${money(total.pay(entry.rate))}',
        textAlign: TextAlign.right,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget shiftPage() => panel([
    workerField(),
    label('Ээлж сонгох'),
    for (var i = 0; i < shifts.length; i++)
      button('${worker.shift == i ? '✓ ' : ''}${shifts[i]}', () {
        persist(
          AttendanceData([
            for (final entry in data.workers)
              if (entry.id == worker.id)
                Worker(entry.id, entry.name, entry.rate, i)
              else
                entry,
          ], data.records),
          () {},
        );
      }, color: worker.shift == i ? yellow : paleBlue),
    feedback(),
  ]);

  Widget profilePage() => panel([
    const Center(
      child: Text(
        '○',
        style: TextStyle(color: Color(0xffd8a400), fontSize: 52),
      ),
    ),
    heading('Админ', large: true, center: true),
    const Text(company, textAlign: TextAlign.center),
    const SizedBox(height: 12),
    small(
      'Сургалтын хувилбар · Өгөгдөл төхөөрөмжид хадгалагдана.',
      center: true,
    ),
    button('Гарах', () => go(Screen.login), color: paleRed, ink: red),
  ]);

  // Дахин ашигладаг виджетүүд нь V3-ын карт, мөр, товч, талбарын хэвийг нэг дор тодорхойлно.
  Widget panel(List<Widget> children) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: border),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );

  Widget heading(String text, {bool large = false, bool center = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          text,
          textAlign: center ? TextAlign.center : null,
          style: TextStyle(
            fontSize: large ? 20 : 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      );

  Widget small(String text, {bool center = false}) => Text(
    text,
    textAlign: center ? TextAlign.center : null,
    style: const TextStyle(color: muted, fontSize: 12, height: 1.5),
  );

  Widget feedback() => notice.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 9),
          child: Text(
            notice,
            style: TextStyle(
              fontSize: 13,
              color: success ? const Color(0xff11773b) : red,
            ),
          ),
        );

  Widget rowWidgets(Widget left, Widget right, {bool divider = true}) =>
      Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: divider
            ? const BoxDecoration(
                border: Border(bottom: BorderSide(color: Color(0xffedf0f5))),
              )
            : null,
        child: Row(
          children: [
            Expanded(child: left),
            const SizedBox(width: 8),
            Flexible(child: right),
          ],
        ),
      );

  Widget line(String title, String value, {bool divider = true}) => rowWidgets(
    Text(title),
    Text(
      value,
      textAlign: TextAlign.right,
      style: const TextStyle(fontWeight: FontWeight.bold),
    ),
    divider: divider,
  );

  Widget button(
    String text,
    VoidCallback? action, {
    Color color = yellow,
    Color ink = navy,
    bool compact = false,
    bool tab = false,
  }) => Padding(
    padding: EdgeInsets.only(top: compact || tab ? 0 : 12),
    child: TextButton(
      style: TextButton.styleFrom(
        minimumSize: Size(compact ? 0 : double.infinity, compact ? 36 : 44),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 8,
          vertical: compact ? 6 : 11,
        ),
        backgroundColor: color,
        foregroundColor: ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      onPressed: action,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: compact
              ? 12
              : tab
              ? 13
              : 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );

  Widget label(String text) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 5),
    child: Text(
      text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
    ),
  );

  Widget labeled(String text, Widget input) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [label(text), input],
  );

  InputDecoration decoration({String? hint, Widget? icon}) => InputDecoration(
    isDense: true,
    filled: true,
    fillColor: Colors.white,
    hintText: hint,
    suffixIcon: icon,
    contentPadding: const EdgeInsets.all(12),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(9)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(9),
      borderSide: const BorderSide(color: Color(0xffc3cfdf)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(9),
      borderSide: const BorderSide(color: Color(0xff4681c2), width: 2),
    ),
  );

  Widget field(
    String title,
    TextEditingController controller, {
    bool obscure = false,
    bool numeric = false,
    bool readOnly = false,
    String? hint,
    ValueChanged<String>? onChanged,
  }) => labeled(
    title,
    TextField(
      controller: controller,
      obscureText: obscure,
      readOnly: readOnly,
      onChanged: onChanged,
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      style: const TextStyle(fontSize: 15),
      decoration: decoration(hint: hint),
    ),
  );

  Widget timeField(String title, TextEditingController controller) => labeled(
    title,
    TextField(
      controller: controller,
      keyboardType: TextInputType.datetime,
      onChanged: (_) => setState(() {}),
      style: const TextStyle(fontSize: 15),
      decoration: decoration(
        hint: 'HH:MM',
        icon: IconButton(
          tooltip: 'Цаг сонгох',
          icon: const Icon(Icons.schedule, size: 18),
          onPressed: () => chooseTime(controller),
        ),
      ),
    ),
  );

  Widget picker(String text, IconData icon, VoidCallback onTap) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(9),
    child: InputDecorator(
      decoration: decoration(),
      child: Row(
        children: [
          Expanded(child: Text(text)),
          Icon(icon, size: 18),
        ],
      ),
    ),
  );

  Widget workerField() => labeled(
    'Ажилтан',
    DropdownButtonFormField<String>(
      key: ValueKey(worker.id),
      initialValue: worker.id,
      isExpanded: true,
      decoration: decoration(),
      items: [
        for (final entry in data.workers)
          DropdownMenuItem(
            value: entry.id,
            child: Text(
              '${entry.name} (${entry.id})',
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: chooseWorker,
    ),
  );

  Widget monthField() => labeled(
    'Тайлангийн сар',
    picker(
      DateFormat('yyyy-MM', 'en_US').format(month),
      Icons.calendar_month_outlined,
      chooseMonth,
    ),
  );

  Widget hero(String title, String value) => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xfffff2c2),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      children: [
        Text(title),
        const SizedBox(height: 5),
        Text(
          value,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 29, fontWeight: FontWeight.bold),
        ),
      ],
    ),
  );
}
