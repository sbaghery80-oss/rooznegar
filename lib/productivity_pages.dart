import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'reminder_service.dart';
import 'package:hijri_date/hijri.dart' as hijri;
import 'package:jalali_date/jalali_date.dart' as jalali;
import 'package:iranian_holidays/iranian_holidays.dart';

String _digitsFa(String value) {
  const en = '0123456789';
  const fa = '۰۱۲۳۴۵۶۷۸۹';
  for (var i = 0; i < en.length; i++) {
    value = value.replaceAll(en[i], fa[i]);
  }
  return value;
}

String _dateKey(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

String _clock(TimeOfDay time) =>
    '${_digitsFa(time.hour.toString().padLeft(2, '0'))}:${_digitsFa(time.minute.toString().padLeft(2, '0'))}';

class _PlanItem {
  _PlanItem(this.minute, this.title, {this.category = '', this.done = false});
  final int minute;
  final String title;
  final String category;
  final bool done;

  Map<String, dynamic> toJson() => {
    'minute': minute, 'title': title, 'category': category, 'done': done,
  };
  factory _PlanItem.fromJson(Map item) => _PlanItem(
    item['minute'] as int,
    item['title']?.toString() ?? '',
    category: item['category']?.toString() ?? '',
    done: item['done'] == true,
  );
}

class DailyPlanPage extends StatefulWidget {
  const DailyPlanPage({super.key});

  @override
  State<DailyPlanPage> createState() => _DailyPlanPageState();
}

class _DailyPlanPageState extends State<DailyPlanPage> {
  final List<_PlanItem> _items = [];
  bool _loading = true;
  late DateTime _selectedDate;
  int _loadGeneration = 0;

  String get _key => 'rooznegar.plan.${_dateKey(_selectedDate)}';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _load();
  }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    final selectedDate = _selectedDate;
    final storageKey = 'rooznegar.plan.${_dateKey(selectedDate)}';
    final prefs = await SharedPreferences.getInstance();
    if (!mounted || generation != _loadGeneration) return;
    final raw = prefs.getString(storageKey);
    final loadedItems = <_PlanItem>[];
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw) as List;
        loadedItems
          ..addAll(decoded.whereType<Map>().map(_PlanItem.fromJson));
        loadedItems.sort((a, b) => a.minute.compareTo(b.minute));
      } catch (_) {}
    }
    if (!mounted || generation != _loadGeneration) return;
    setState(() {
      _items
        ..clear()
        ..addAll(loadedItems);
    });
    for (final item in loadedItems) {
      final reminderTime = DateTime(
        selectedDate.year, selectedDate.month, selectedDate.day,
        item.minute ~/ 60, item.minute % 60,
      );
      if (!item.done && reminderTime.isAfter(DateTime.now())) {
        await _schedulePlanReminder(item, date: selectedDate);
        if (!mounted || generation != _loadGeneration) return;
      }
    }
    if (mounted && generation == _loadGeneration) {
      setState(() => _loading = false);
    }
  }

  Future<void> _changeDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'انتخاب روز برنامه‌ریزی',
    );
    if (!mounted || picked == null) return;
    _loadGeneration++;
    setState(() {
      _selectedDate = DateTime(picked.year, picked.month, picked.day);
      _items.clear();
      _loading = true;
    });
    await _load();
  }

  Future<void> _save() async {
    final storageKey = _key;
    final serializedItems = jsonEncode(_items.map((e) => e.toJson()).toList());
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, serializedItems);
  }

  Future<void> _add([_PlanItem? existing]) async {
    final titleController = TextEditingController(text: existing?.title ?? '');
    final categoryController = TextEditingController(text: existing?.category ?? '');
    TimeOfDay selected = existing == null
        ? const TimeOfDay(hour: 8, minute: 0)
        : TimeOfDay(hour: existing.minute ~/ 60, minute: existing.minute % 60);
    final result = await showDialog<_PlanItem>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: Text(existing == null ? 'افزودن به برنامه روز' : 'ویرایش برنامه'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                autofocus: true,
                textDirection: TextDirection.rtl,
                decoration: const InputDecoration(labelText: 'عنوان کار'),
              ),
              TextField(
                controller: categoryController,
                textDirection: TextDirection.rtl,
                decoration: const InputDecoration(labelText: 'دسته‌بندی (اختیاری)'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: selected,
                    helpText: 'ساعت انجام کار',
                  );
                  if (picked != null) refresh(() => selected = picked);
                },
                icon: const Icon(Icons.access_time),
                label: Text('ساعت: ${_clock(selected)}'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('انصراف')),
            FilledButton(
              onPressed: () {
                final title = titleController.text.trim();
                if (title.isNotEmpty) {
                  Navigator.pop(dialogContext, _PlanItem(
                    selected.hour * 60 + selected.minute,
                    title,
                    category: categoryController.text.trim(),
                    done: existing?.done ?? false,
                  ));
                }
              },
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );
    titleController.dispose();
    categoryController.dispose();
    if (result != null) {
      final timeConflict = _items.any((item) =>
          item.minute == result.minute && !identical(item, existing));
      if (timeConflict) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('برای این ساعت برنامه‌ای ثبت شده است؛ ساعت دیگری انتخاب کن.')),
          );
        }
        return;
      }
      if (existing != null) {
        await ReminderService.cancel(_planReminderId(existing));
      }
      setState(() {
        if (existing != null) _items.remove(existing);
        _items.add(result);
      });
      _items.sort((a, b) => a.minute.compareTo(b.minute));
      await _save();
      await _schedulePlanReminder(result);
    }
  }

  String _planReminderId(_PlanItem item, {DateTime? date}) {
    final reminderDate = date ?? _selectedDate;
    return 'plan.${_dateKey(reminderDate)}.${item.minute}';
  }

  Future<void> _schedulePlanReminder(_PlanItem item, {DateTime? date}) async {
    final reminderDate = date ?? _selectedDate;
    final scheduledAt = DateTime(
      reminderDate.year, reminderDate.month, reminderDate.day,
      item.minute ~/ 60, item.minute % 60,
    );
    await ReminderService.schedule(
      id: _planReminderId(item, date: reminderDate),
      title: 'یادآوری برنامه روز',
      body: item.title,
      dateTime: scheduledAt,
      repeatYearly: false,
    );
  }

  Future<void> _toggleDone(_PlanItem item, bool? value) async {
    final index = _items.indexOf(item);
    if (index < 0) return;
    setState(() {
      _items[index] = _PlanItem(
        item.minute,
        item.title,
        category: item.category,
        done: value ?? false,
      );
    });
    await _save();
    if (value == true) {
      await ReminderService.cancel(_planReminderId(item));
    } else {
      await _schedulePlanReminder(_items[index]);
    }
  }

  Future<void> _delete(_PlanItem item) async {
    setState(() => _items.remove(item));
    await _save();
    await ReminderService.cancel(_planReminderId(item));
  }

  @override
  Widget build(BuildContext context) {
    final date = jalaliLabel(_selectedDate);
    final completed = _items.where((item) => item.done).length;
    final progress = _items.isEmpty ? 0.0 : completed / _items.length;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('برنامه ساعتی روز')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _add,
          icon: const Icon(Icons.add),
          label: const Text('افزودن برنامه'),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                children: [
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topRight,
                          end: Alignment.bottomLeft,
                          colors: [
                            Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.82),
                            Theme.of(context).cardColor,
                          ],
                        ),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Row(children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.45)),
                          ),
                          child: Icon(Icons.event_note, size: 27, color: Theme.of(context).colorScheme.primary),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('برنامه‌ریزی ساعت‌به‌ساعت', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                          const SizedBox(height: 4),
                          OutlinedButton.icon(
                            onPressed: _changeDate,
                            icon: const Icon(Icons.calendar_month_outlined, size: 18),
                            label: Text(date),
                          ),
                          const SizedBox(height: 5),
                          Text('${_digitsFa(completed.toString())} از ${_digitsFa(_items.length.toString())} کار انجام شده',
                            style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                          const SizedBox(height: 7),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 6,
                              backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.10),
                            ),
                          ),
                        ])),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_items.isEmpty)
                    const Card(child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(children: [
                        Icon(Icons.schedule, size: 42),
                        SizedBox(height: 10),
                        Text('هنوز برنامه‌ای ثبت نکرده‌ای', style: TextStyle(fontWeight: FontWeight.w700)),
                        SizedBox(height: 6),
                        Text('روز موردنظرت را انتخاب کن و برنامه‌ات را ساعت‌به‌ساعت وارد کن.', textAlign: TextAlign.center),
                      ]),
                    ))
                  else
                    ..._items.map((item) => Card(
                      child: ListTile(
                        leading: Checkbox(
                          value: item.done,
                          onChanged: (value) => _toggleDone(item, value),
                        ),
                        title: Text(
                          item.title,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            decoration: item.done ? TextDecoration.lineThrough : null,
                            color: item.done ? Colors.grey : null,
                          ),
                        ),
                        subtitle: Text('${_digitsFa((item.minute ~/ 60).toString().padLeft(2, '0'))}:${_digitsFa((item.minute % 60).toString().padLeft(2, '0'))}${item.category.isEmpty ? '' : ' • ${item.category}'}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(icon: const Icon(Icons.edit_outlined), tooltip: 'ویرایش', onPressed: () => _add(item)),
                            IconButton(icon: const Icon(Icons.delete_outline), tooltip: 'حذف', onPressed: () => _delete(item)),
                          ],
                        ),
                      ),
                    )),
                ],
              ),
      ),
    );
  }
}

class _Activity {
  _Activity({required this.title, required this.category, required this.start, required this.end});
  final String title;
  final String category;
  final DateTime start;
  final DateTime end;

  Map<String, dynamic> toJson() => {
    'title': title, 'category': category,
    'start': start.toIso8601String(), 'end': end.toIso8601String(),
  };

  factory _Activity.fromJson(Map item) => _Activity(
    title: item['title']?.toString() ?? '',
    category: item['category']?.toString() ?? '',
    start: DateTime.parse(item['start'].toString()),
    end: DateTime.parse(item['end'].toString()),
  );

  Duration get duration => end.difference(start);
}

class ActivityLogPage extends StatefulWidget {
  const ActivityLogPage({super.key});

  @override
  State<ActivityLogPage> createState() => _ActivityLogPageState();
}

class _ActivityLogPageState extends State<ActivityLogPage> {
  final List<_Activity> _activities = [];
  Timer? _ticker;
  bool _loading = true;
  DateTime _selectedDate = DateTime.now();
  DateTime? _runningStart;
  String? _runningTitle;
  String? _runningCategory;

  String _activitiesKey(DateTime date) => 'rooznegar.activities.${_dateKey(date)}';
  String get _todayKey => _activitiesKey(_selectedDate);
  static const _runningKey = 'rooznegar.activity.running';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final raw = prefs.getString(_todayKey);
      if (raw != null) {
        final decoded = jsonDecode(raw) as List;
        _activities.addAll(decoded.whereType<Map>().map(_Activity.fromJson));
      }
      final running = prefs.getString(_runningKey);
      if (running != null) {
        final data = jsonDecode(running) as Map;
        _runningStart = DateTime.parse(data['start'].toString());
        _runningTitle = data['title']?.toString();
        _runningCategory = data['category']?.toString();
        _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted) setState(() {});
        });
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _saveActivities() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_todayKey, jsonEncode(_activities.map((e) => e.toJson()).toList()));
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'انتخاب روز فعالیت‌ها',
    );
    if (picked == null) return;
    final date = DateTime(picked.year, picked.month, picked.day);
    if (_dateKey(date) == _dateKey(_selectedDate)) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_activitiesKey(date));
    final loaded = <_Activity>[];
    try {
      if (raw != null) {
        loaded.addAll((jsonDecode(raw) as List).whereType<Map>().map(_Activity.fromJson));
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _selectedDate = date;
      _activities
        ..clear()
        ..addAll(loaded);
    });
  }

  Future<void> _startTimer() async {
    final titleController = TextEditingController();
    final categoryController = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('شروع ثبت فعالیت'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: titleController, autofocus: true, textDirection: TextDirection.rtl, decoration: const InputDecoration(labelText: 'عنوان فعالیت')),
          TextField(controller: categoryController, textDirection: TextDirection.rtl, decoration: const InputDecoration(labelText: 'دسته‌بندی (اختیاری)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(context, titleController.text.trim().isNotEmpty), child: const Text('شروع تایمر')),
        ],
      ),
    );
    final title = titleController.text.trim();
    final category = categoryController.text.trim();
    titleController.dispose();
    categoryController.dispose();
    if (ok != true || title.isEmpty) return;
    final start = DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_runningKey, jsonEncode({
      'start': start.toIso8601String(), 'title': title, 'category': category,
    }));
    setState(() {
      _runningStart = start;
      _runningTitle = title;
      _runningCategory = category;
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    });
  }

  Future<void> _stopTimer() async {
    final start = _runningStart;
    if (start == null) return;
    final end = DateTime.now();
    final activity = _Activity(
      title: _runningTitle ?? '',
      category: _runningCategory ?? '',
      start: start,
      end: end,
    );
    // فعالیت تایمر همیشه در تاریخ شروع خودش ذخیره می‌شود؛ حتی اگر صفحه روز دیگری را نشان دهد.
    final prefs = await SharedPreferences.getInstance();
    final key = _activitiesKey(start);
    final savedForStartDate = <_Activity>[];
    try {
      final raw = prefs.getString(key);
      if (raw != null) {
        savedForStartDate.addAll((jsonDecode(raw) as List)
            .whereType<Map>()
            .map(_Activity.fromJson));
      }
    } catch (_) {}
    savedForStartDate.add(activity);
    await prefs.setString(key, jsonEncode(savedForStartDate.map((item) => item.toJson()).toList()));
    if (_dateKey(_selectedDate) == _dateKey(start)) {
      _activities
        ..clear()
        ..addAll(savedForStartDate);
    }
    _ticker?.cancel();
    _ticker = null;
    _runningStart = null;
    _runningTitle = null;
    _runningCategory = null;
    await prefs.remove(_runningKey);
    if (mounted) setState(() {});
  }

  Future<void> _addManual([_Activity? existing]) async {
    final titleController = TextEditingController(text: existing?.title ?? '');
    final categoryController = TextEditingController(text: existing?.category ?? '');
    final initialDate = existing?.start ?? _selectedDate;
    var activityDate = DateTime(initialDate.year, initialDate.month, initialDate.day);
    TimeOfDay start = TimeOfDay.fromDateTime(existing?.start ?? DateTime.now().subtract(const Duration(hours: 1)));
    TimeOfDay end = TimeOfDay.fromDateTime(existing?.end ?? DateTime.now());
    final result = await showDialog<_Activity>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: Text(existing == null ? 'ثبت دستی فعالیت' : 'ویرایش فعالیت'),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: titleController, autofocus: true, textDirection: TextDirection.rtl, decoration: const InputDecoration(labelText: 'عنوان فعالیت')),
            TextField(controller: categoryController, textDirection: TextDirection.rtl, decoration: const InputDecoration(labelText: 'دسته‌بندی (اختیاری)')),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: activityDate,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                  helpText: 'تاریخ فعالیت',
                );
                if (picked != null) refresh(() => activityDate = DateTime(picked.year, picked.month, picked.day));
              },
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text('تاریخ: ${jalaliLabel(activityDate)}'),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                final value = await showTimePicker(context: context, initialTime: start, helpText: 'زمان شروع');
                if (value != null) refresh(() => start = value);
              },
              icon: const Icon(Icons.play_arrow), label: Text('شروع: ${_clock(start)}'),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                final value = await showTimePicker(context: context, initialTime: end, helpText: 'زمان پایان');
                if (value != null) refresh(() => end = value);
              },
              icon: const Icon(Icons.stop), label: Text('پایان: ${_clock(end)}'),
            ),
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('انصراف')),
            FilledButton(
              onPressed: () {
                final title = titleController.text.trim();
                if (title.isEmpty) return;
                var from = DateTime(activityDate.year, activityDate.month, activityDate.day, start.hour, start.minute);
                var to = DateTime(activityDate.year, activityDate.month, activityDate.day, end.hour, end.minute);
                if (!to.isAfter(from)) to = to.add(const Duration(days: 1));
                Navigator.pop(dialogContext, _Activity(
                  title: title, category: categoryController.text.trim(), start: from, end: to,
                ));
              },
              child: Text(existing == null ? 'ثبت' : 'ذخیره تغییرات'),
            ),
          ],
        ),
      ),
    );
    titleController.dispose();
    categoryController.dispose();
    if (result != null) {
      final resultDate = DateTime(result.start.year, result.start.month, result.start.day);
      if (existing != null && _dateKey(existing.start) != _dateKey(resultDate)) {
        final prefs = await SharedPreferences.getInstance();
        final oldKey = _activitiesKey(existing.start);
        final oldRows = <_Activity>[];
        try {
          final raw = prefs.getString(oldKey);
          if (raw != null) oldRows.addAll((jsonDecode(raw) as List).whereType<Map>().map(_Activity.fromJson));
        } catch (_) {}
        oldRows.removeWhere((item) => item.start == existing.start && item.end == existing.end && item.title == existing.title);
        await prefs.setString(oldKey, jsonEncode(oldRows.map((item) => item.toJson()).toList()));
      }
      if (_dateKey(resultDate) != _dateKey(_selectedDate)) {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString(_activitiesKey(resultDate));
        final loaded = <_Activity>[];
        try {
          if (raw != null) loaded.addAll((jsonDecode(raw) as List).whereType<Map>().map(_Activity.fromJson));
        } catch (_) {}
        setState(() {
          _selectedDate = resultDate;
          _activities
            ..clear()
            ..addAll(loaded);
        });
      }
      setState(() {
        if (existing == null || _dateKey(resultDate) != _dateKey(existing.start)) {
          _activities.add(result);
        } else {
          final index = _activities.indexOf(existing);
          if (index >= 0) _activities[index] = result;
        }
      });
      await _saveActivities();
    }
  }

  Future<void> _deleteActivity(_Activity activity) async {
    setState(() => _activities.remove(activity));
    await _saveActivities();
  }

  Map<String, Duration> _categoryTotals() {
    final totals = <String, Duration>{};
    for (final activity in _activities) {
      final name = activity.category.trim().isEmpty ? 'بدون دسته‌بندی' : activity.category.trim();
      totals[name] = (totals[name] ?? Duration.zero) + activity.duration;
    }
    return totals;
  }

  String _duration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    return '${_digitsFa(hours.toString())} ساعت و ${_digitsFa(minutes.toString())} دقیقه';
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = _activities.fold<Duration>(Duration.zero, (sum, item) => sum + item.duration);
    final runningElapsed = _runningStart == null ? Duration.zero : DateTime.now().difference(_runningStart!);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text('فعالیت‌های ${jalaliLabel(_selectedDate)}'),
          actions: [IconButton(
            tooltip: 'انتخاب تاریخ',
            onPressed: _selectDate,
            icon: const Icon(Icons.calendar_month_outlined),
          )],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _addManual,
          icon: const Icon(Icons.edit_note),
          label: const Text('ثبت دستی'),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                children: [
                  Card(child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('ثبت زمان واقعی فعالیت‌ها', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                      const SizedBox(height: 4),
                      Text('روز انتخاب‌شده: ${jalaliLabel(_selectedDate)}', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      const Text('برای ثبت خودکار زمان، تایمر را شروع و پس از پایان متوقف کن. اگر تایمر را فراموش کردی، از ثبت دستی استفاده کن.'),
                      const SizedBox(height: 14),
                      if (_runningStart == null)
                        SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: _startTimer, icon: const Icon(Icons.play_arrow), label: const Text('شروع تایمر فعالیت')))
                      else ...[
                        Text(_runningTitle ?? '', style: const TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 5),
                        Text('زمان سپری‌شده: ${_duration(runningElapsed)}', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 10),
                        SizedBox(width: double.infinity, child: FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
                          onPressed: _stopTimer, icon: const Icon(Icons.stop), label: const Text('پایان فعالیت و ذخیره زمان'),
                        )),
                      ],
                    ]),
                  )),
                  const SizedBox(height: 12),
                  Card(child: ListTile(
                    leading: const Icon(Icons.timelapse),
                    title: const Text('مجموع زمان ثبت‌شده'),
                    subtitle: Text(_duration(total), style: const TextStyle(fontWeight: FontWeight.w700)),
                  )),
                  const SizedBox(height: 8),
                  const Text('زمان هر دسته‌بندی', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                  const SizedBox(height: 8),
                  if (_activities.isNotEmpty)
                    ..._categoryTotals().entries.map((entry) => Card(
                      child: ListTile(
                        leading: const Icon(Icons.pie_chart_outline),
                        title: Text(entry.key),
                        trailing: Text(_duration(entry.value), style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ))
                  else
                    const Card(child: Padding(
                      padding: EdgeInsets.all(14),
                      child: Text('پس از ثبت فعالیت‌ها، مجموع زمان هر دسته‌بندی اینجا نمایش داده می‌شود.', textAlign: TextAlign.center),
                    )),
                  const SizedBox(height: 8),
                  const Text('فعالیت‌های ثبت‌شده', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                  const SizedBox(height: 8),
                  if (_activities.isEmpty)
                    const Card(child: Padding(
                      padding: EdgeInsets.all(22),
                      child: Text('هنوز فعالیتی ثبت نشده است.', textAlign: TextAlign.center),
                    ))
                  else
                    ..._activities.reversed.map((activity) => Card(
                      child: ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.task_alt)),
                        title: Text(activity.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${_clock(TimeOfDay.fromDateTime(activity.start))} تا ${_clock(TimeOfDay.fromDateTime(activity.end))}'
                            '${activity.category.isEmpty ? '' : ' • ${activity.category}'}'
                            '\n${_duration(activity.duration)}'),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'ویرایش فعالیت',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _addManual(activity),
                            ),
                            IconButton(
                              tooltip: 'حذف فعالیت',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _deleteActivity(activity),
                            ),
                          ],
                        ),
                      ),
                    )),
                ],
              ),
      ),
    );
  }
}


class ReportsOverviewPage extends StatefulWidget {
  const ReportsOverviewPage({super.key});

  @override
  State<ReportsOverviewPage> createState() => _ReportsOverviewPageState();
}

class _ReportsOverviewPageState extends State<ReportsOverviewPage> {
  bool _loading = true;
  String _period = 'week';
  Map<String, Duration> _totals = {};
  Duration _overall = Duration.zero;
  int _activityCount = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final start = _period == 'week'
        ? DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6))
        : DateTime(now.year, now.month, 1);
    final totals = <String, Duration>{};
    var overall = Duration.zero;
    var count = 0;
    for (final key in prefs.getKeys().where((key) => key.startsWith('rooznegar.activities.'))) {
      final rawDate = key.substring('rooznegar.activities.'.length);
      DateTime date;
      try {
        date = DateTime.parse(rawDate);
      } catch (_) {
        continue;
      }
      if (date.isBefore(start) || date.isAfter(DateTime(now.year, now.month, now.day))) continue;
      final raw = prefs.getString(key);
      if (raw == null) continue;
      try {
        final decoded = jsonDecode(raw) as List;
        for (final row in decoded.whereType<Map>()) {
          final activity = _Activity.fromJson(row);
          if (activity.duration.isNegative || activity.duration == Duration.zero) continue;
          final category = activity.category.trim().isEmpty ? 'بدون دسته‌بندی' : activity.category.trim();
          totals[category] = (totals[category] ?? Duration.zero) + activity.duration;
          overall += activity.duration;
          count++;
        }
      } catch (_) {}
    }
    if (!mounted) return;
    setState(() {
      _totals = totals;
      _overall = overall;
      _activityCount = count;
      _loading = false;
    });
  }

  String _duration(Duration value) {
    final hours = value.inHours;
    final minutes = value.inMinutes.remainder(60);
    return '${_digitsFa(hours.toString())} ساعت و ${_digitsFa(minutes.toString())} دقیقه';
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('گزارش‌های عملکرد')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 'week', label: Text('هفت روز اخیر')),
                      ButtonSegment(value: 'month', label: Text('ماه جاری')),
                    ],
                    selected: {_period},
                    onSelectionChanged: (value) {
                      setState(() {
                        _period = value.first;
                        _loading = true;
                      });
                      _load();
                    },
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('مجموع زمان فعالیت‌ها', style: TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        Text(_duration(_overall), style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Theme.of(context).colorScheme.primary)),
                        const SizedBox(height: 4),
                        Text('${_digitsFa(_activityCount.toString())} فعالیت ثبت‌شده'),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('زمان به تفکیک دسته‌بندی', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  if (_totals.isEmpty)
                    const Card(child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text('در این بازه هنوز فعالیتی ثبت نشده است.', textAlign: TextAlign.center),
                    ))
                  else
                    ...(_totals.entries.toList()
                      ..sort((a, b) => b.value.compareTo(a.value)))
                        .map((entry) => Card(
                          child: ListTile(
                            leading: const Icon(Icons.pie_chart_outline),
                            title: Text(entry.key),
                            trailing: Text(_duration(entry.value), style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        )),
                ],
              ),
      ),
    );
  }
}


class CategoryManagerPage extends StatefulWidget {
  const CategoryManagerPage({super.key});

  @override
  State<CategoryManagerPage> createState() => _CategoryManagerPageState();
}

class _CategoryManagerPageState extends State<CategoryManagerPage> {
  static const _storageKey = 'rooznegar.user.categories';
  final List<String> _categories = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _categories
      ..clear()
      ..addAll(prefs.getStringList(_storageKey) ?? []);
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_storageKey, _categories);
  }

  Future<void> _add([String? existing]) async {
    final controller = TextEditingController(text: existing ?? '');
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(existing == null ? 'دسته‌بندی جدید' : 'ویرایش دسته‌بندی'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textDirection: TextDirection.rtl,
          decoration: const InputDecoration(labelText: 'نام دسته‌بندی'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('انصراف')),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(existing == null ? 'افزودن' : 'ذخیره'),
          ),
        ],
      ),
    );
    controller.dispose();
    final name = value?.trim() ?? '';
    if (name.isEmpty || (_categories.contains(name) && name != existing)) return;
    setState(() {
      if (existing == null) {
        _categories.add(name);
      } else {
        final index = _categories.indexOf(existing);
        if (index >= 0) _categories[index] = name;
      }
    });
    await _save();
  }

  Future<void> _delete(String name) async {
    setState(() => _categories.remove(name));
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('مدیریت دسته‌بندی‌ها')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _add,
          icon: const Icon(Icons.add),
          label: const Text('دسته‌بندی جدید'),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _categories.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: Text('هنوز دسته‌بندی‌ای نساخته‌ای. دسته‌بندی‌ها را مطابق نیاز خودت اضافه کن.', textAlign: TextAlign.center),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                    children: _categories.map((name) => Card(
                      child: ListTile(
                        leading: const Icon(Icons.label_outline),
                        title: Text(name),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'ویرایش دسته‌بندی',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _add(name),
                            ),
                            IconButton(
                              tooltip: 'حذف دسته‌بندی',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _delete(name),
                            ),
                          ],
                        ),
                      ),
                    )).toList(),
                  ),
      ),
    );
  }
}


List<int> _jalaliParts(DateTime date) {
  const monthDays = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
  final gy = date.year;
  final gm = date.month;
  final gd = date.day;
  final gy2 = gm > 2 ? gy + 1 : gy;
  var days = 355666 +
      365 * gy +
      (gy2 + 3) ~/ 4 -
      (gy2 + 99) ~/ 100 +
      (gy2 + 399) ~/ 400 +
      gd +
      monthDays[gm - 1];
  var jy = -1595 + 33 * (days ~/ 12053);
  days %= 12053;
  jy += 4 * (days ~/ 1461);
  days %= 1461;
  if (days > 365) {
    jy += (days - 1) ~/ 365;
    days = (days - 1) % 365;
  }
  int jm;
  int jd;
  if (days < 186) {
    jm = 1 + days ~/ 31;
    jd = 1 + days % 31;
  } else {
    jm = 7 + (days - 186) ~/ 30;
    jd = 1 + (days - 186) % 30;
  }
  return [jy, jm, jd];
}


String hijriLabel(DateTime date) {
  const months = [
    'محرم', 'صفر', 'ربیع‌الاول', 'ربیع‌الثانی',
    'جمادی‌الاول', 'جمادی‌الثانی', 'رجب', 'شعبان',
    'رمضان', 'شوال', 'ذی‌القعده', 'ذی‌الحجه',
  ];
  final hijriDate = hijri.HijriDate.fromDate(date);
  return '${_digitsFa(hijriDate.hDay.toString())} ${months[hijriDate.hMonth - 1]} ${_digitsFa(hijriDate.hYear.toString())} قمری';
}

String jalaliLabel(DateTime date) {
  const months = [
    'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
    'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند',
  ];
  final parts = _jalaliParts(date);
  return '${_digitsFa(parts[2].toString())} ${months[parts[1] - 1]} ${_digitsFa(parts[0].toString())}';
}

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  DateTime _anchor = DateTime.now();
  late DateTime _firstDay;
  late int _year;
  late int _month;
  late int _monthLength;
  DateTime? _selected;
  List<String> _tasks = [];
  List<_PlanItem> _dayPlan = [];
  List<_PersonalEvent> _dayEvents = [];
  List<String> _religiousEvents = [];
  List<String> _iranianOccasions = [];
  int _activityCount = 0;
  bool _loadingDay = false;
  int _dayLoadGeneration = 0;

  static const _months = [
    'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
    'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند',
  ];
  static const _weekdays = ['شنبه', 'یکشنبه', 'دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنجشنبه', 'جمعه'];

  @override
  void initState() {
    super.initState();
    _calculateMonth();
    _selected = DateTime.now();
    _loadSelectedDay();
  }

  void _calculateMonth() {
    final parts = _jalaliParts(_anchor);
    _year = parts[0];
    _month = parts[1];
    var first = DateTime(_anchor.year, _anchor.month, _anchor.day);
    for (var i = 0; i < 32; i++) {
      final current = _jalaliParts(first);
      if (current[0] == _year && current[1] == _month && current[2] == 1) break;
      first = first.subtract(const Duration(days: 1));
    }
    _firstDay = first;
    var length = 0;
    for (var i = 0; i < 32; i++) {
      final current = _jalaliParts(first.add(Duration(days: i)));
      if (current[0] != _year || current[1] != _month) break;
      length++;
    }
    _monthLength = length;
  }

  String _key(String prefix, DateTime date) =>
      '$prefix.${_dateKey(date)}';

  Future<void> _loadSelectedDay() async {
    final date = _selected;
    if (date == null) return;
    final requestGeneration = ++_dayLoadGeneration;
    setState(() => _loadingDay = true);
    final prefs = await SharedPreferences.getInstance();
    // Ignore stale responses when the user selects another day before this load completes.
    if (!mounted || requestGeneration != _dayLoadGeneration) return;
    final taskRaw = prefs.getString(_key('rooznegar.tasks', date));
    final activityRaw = prefs.getString(_key('rooznegar.activities', date));
    final planRaw = prefs.getString(_key('rooznegar.plan', date));
    final eventsRaw = prefs.getString('rooznegar.personal.events');
    var tasks = <String>[];
    var dayPlan = <_PlanItem>[];
    var dayEvents = <_PersonalEvent>[];
    var religiousEvents = <String>[];
    var iranianOccasions = <String>[];
    var count = 0;
    try {
      if (taskRaw != null) {
        tasks = (jsonDecode(taskRaw) as List)
            .whereType<Map>()
            .map((item) => item['title']?.toString() ?? '')
            .where((title) => title.isNotEmpty)
            .toList();
      }
    } catch (_) {}
    try {
      if (activityRaw != null) count = (jsonDecode(activityRaw) as List).length;
    } catch (_) {}
    try {
      if (planRaw != null) {
        dayPlan = (jsonDecode(planRaw) as List)
            .whereType<Map>()
            .map(_PlanItem.fromJson)
            .toList()
          ..sort((a, b) => a.minute.compareTo(b.minute));
      }
    } catch (_) {}
    try {
      final hijriDate = hijri.HijriDate.fromDate(date);
      religiousEvents = hijri.IslamicEventsManager
          .getEventsInMonth(hijriDate.hMonth)
          .where((event) => event.days.contains(hijriDate.hDay))
          .map((event) => event.titleArabic)
          .toList();
    } catch (_) {}
    try {
      final source = OfflineHolidaySource();
      final persianDate = jalali.PersianDate.fromGregorian(
        date.year, date.month, date.day,
      );
      final holidayInfo = source.dayOf(persianDate);
      iranianOccasions = holidayInfo.holidays
          .map((holiday) => holiday.description)
          .toList();
    } catch (_) {}
    try {
      if (eventsRaw != null) {
        dayEvents = (jsonDecode(eventsRaw) as List)
            .whereType<Map>()
            .map(_PersonalEvent.fromJson)
            .where((event) => event.dateTime.year == date.year &&
                event.dateTime.month == date.month &&
                event.dateTime.day == date.day ||
                event.repeatYearly &&
                event.dateTime.month == date.month &&
                event.dateTime.day == date.day)
            .toList();
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _tasks = tasks;
      _dayPlan = dayPlan;
      _dayEvents = dayEvents;
      _religiousEvents = religiousEvents;
      _iranianOccasions = iranianOccasions;
      _activityCount = count;
      _loadingDay = false;
    });
  }

  void _moveMonth(int amount) {
    // Invalidate any day request still loading from the previous month.
    _dayLoadGeneration++;
    final next = _firstDay.add(Duration(days: amount > 0 ? _monthLength + 1 : -2));
    setState(() {
      _anchor = next;
      _calculateMonth();
      _selected = null;
      _tasks = [];
      _dayPlan = [];
      _dayEvents = [];
      _religiousEvents = [];
      _iranianOccasions = [];
      _activityCount = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final offset = (_firstDay.weekday + 1) % 7;
    final cellCount = ((offset + _monthLength + 6) ~/ 7) * 7;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              IconButton(onPressed: () => _moveMonth(-1), icon: const Icon(Icons.chevron_right)),
              Expanded(
                child: Text('${_months[_month - 1]} ${_digitsFa(_year.toString())}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
              ),
              IconButton(onPressed: () => _moveMonth(1), icon: const Icon(Icons.chevron_left)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: _weekdays.map((day) => Expanded(
              child: Center(child: Text(day.substring(0, day.length > 3 ? 3 : day.length),
                style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700))),
            )).toList(),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: cellCount,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7, mainAxisSpacing: 5, crossAxisSpacing: 5, childAspectRatio: 0.92,
            ),
            itemBuilder: (context, index) {
              final dayNumber = index - offset + 1;
              if (dayNumber < 1 || dayNumber > _monthLength) return const SizedBox.shrink();
              final date = _firstDay.add(Duration(days: dayNumber - 1));
              final selected = _selected != null &&
                  _selected!.year == date.year && _selected!.month == date.month && _selected!.day == date.day;
              final today = DateTime.now();
              final isToday = today.year == date.year && today.month == date.month && today.day == date.day;
              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  setState(() => _selected = date);
                  _loadSelectedDay();
                },
                child: Container(
                  decoration: BoxDecoration(
                    gradient: selected
                        ? LinearGradient(
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                            colors: [
                              Theme.of(context).colorScheme.primary,
                              Color.lerp(Theme.of(context).colorScheme.primary, Theme.of(context).colorScheme.secondary, 0.34)!,
                            ],
                          )
                        : null,
                    color: selected ? null : (isToday
                        ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.09)
                        : Theme.of(context).cardColor),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: selected
                          ? Theme.of(context).colorScheme.secondary
                          : (isToday ? Theme.of(context).colorScheme.secondary.withValues(alpha: 0.8) : Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.55)),
                      width: selected || isToday ? 1.3 : 0.8,
                    ),
                    boxShadow: selected
                        ? [BoxShadow(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.20), blurRadius: 9, offset: const Offset(0, 3))]
                        : null,
                  ),
                  child: Center(child: Text(_digitsFa(dayNumber.toString()),
                    style: TextStyle(fontWeight: FontWeight.w900, color: selected ? Colors.white : null))),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          if (_selected != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(jalaliLabel(_selected!), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
                  const SizedBox(height: 4),
                  Text(hijriLabel(_selected!), style: TextStyle(color: Theme.of(context).colorScheme.secondary, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  if (_loadingDay)
                    const Center(child: CircularProgressIndicator())
                  else ...[
                    Text('کارهای ثبت‌شده: ${_digitsFa(_tasks.length.toString())}'),
                    const SizedBox(height: 4),
                    Text('فعالیت‌های ثبت‌شده: ${_digitsFa(_activityCount.toString())}'),
                    if (_dayPlan.isNotEmpty) ...[
                      const Divider(height: 18),
                      const Text('برنامه ساعتی', style: TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      ..._dayPlan.map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(children: [
                          Text('${_digitsFa((item.minute ~/ 60).toString().padLeft(2, '0'))}:${_digitsFa((item.minute % 60).toString().padLeft(2, '0'))}',
                            style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w700)),
                          const SizedBox(width: 10),
                          Expanded(child: Text(item.title)),
                        ]),
                      )),
                    ],
                    if (_iranianOccasions.isNotEmpty) ...[
                      const Divider(height: 18),
                      const Text('مناسبت‌ها و تعطیلات رسمی ایران', style: TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      ..._iranianOccasions.toSet().map((event) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(children: [
                          const Icon(Icons.flag_outlined, size: 17),
                          const SizedBox(width: 8),
                          Expanded(child: Text(event)),
                        ]),
                      )),
                    ],
                    if (_religiousEvents.isNotEmpty) ...[
                      const Divider(height: 18),
                      const Text('مناسبت‌های قمری', style: TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      ..._religiousEvents.map((event) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(children: [
                          const Icon(Icons.stars_outlined, size: 17),
                          const SizedBox(width: 8),
                          Expanded(child: Text(event)),
                        ]),
                      )),
                    ],
                    if (_dayEvents.isNotEmpty) ...[
                      const Divider(height: 18),
                      const Text('رویدادها', style: TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      ..._dayEvents.map((event) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(children: [
                          const Icon(Icons.event, size: 17),
                          const SizedBox(width: 8),
                          Expanded(child: Text('${event.title} • ${_clock(TimeOfDay.fromDateTime(event.dateTime))}')),
                        ]),
                      )),
                    ],
                    if (_tasks.isNotEmpty) ...[
                      const Divider(height: 18),
                      ..._tasks.map((task) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(children: [const Icon(Icons.circle, size: 6), const SizedBox(width: 8), Expanded(child: Text(task))]),
                      )),
                    ],
                  ],
                ]),
              ),
            ),
          const SizedBox(height: 8),
          const Text('تاریخ‌های این تقویم بر پایه تقویم شمسی محاسبه می‌شوند.', textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: Colors.grey)),
        ],
      ),
    );
  }
}


class _PersonalEvent {
  _PersonalEvent({
    required this.id,
    required this.title,
    required this.note,
    required this.dateTime,
    required this.repeatYearly,
  });

  final String id;
  final String title;
  final String note;
  final DateTime dateTime;
  final bool repeatYearly;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'note': note,
    'dateTime': dateTime.toIso8601String(),
    'repeatYearly': repeatYearly,
  };

  factory _PersonalEvent.fromJson(Map item) => _PersonalEvent(
    id: item['id']?.toString() ?? DateTime.now().microsecondsSinceEpoch.toString(),
    title: item['title']?.toString() ?? '',
    note: item['note']?.toString() ?? '',
    dateTime: DateTime.parse(item['dateTime'].toString()),
    repeatYearly: item['repeatYearly'] == true,
  );
}

class PersonalEventsPage extends StatefulWidget {
  const PersonalEventsPage({super.key});

  @override
  State<PersonalEventsPage> createState() => _PersonalEventsPageState();
}

class _PersonalEventsPageState extends State<PersonalEventsPage> {
  static const _storageKey = 'rooznegar.personal.events';
  final List<_PersonalEvent> _events = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await ReminderService.initialize();
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    try {
      final raw = prefs.getString(_storageKey);
      if (raw != null) {
        _events
          ..clear()
          ..addAll((jsonDecode(raw) as List)
              .whereType<Map>()
              .map(_PersonalEvent.fromJson));
        _events.sort((a, b) => a.dateTime.compareTo(b.dateTime));
        for (final event in _events) {
          await ReminderService.schedule(
            id: event.id,
            title: event.title,
            body: event.note,
            dateTime: event.dateTime,
            repeatYearly: event.repeatYearly,
          );
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(_events.map((event) => event.toJson()).toList()),
    );
  }

  Future<void> _edit([_PersonalEvent? existing]) async {
    final titleController = TextEditingController(text: existing?.title ?? '');
    final noteController = TextEditingController(text: existing?.note ?? '');
    var date = existing?.dateTime ?? DateTime.now().add(const Duration(days: 1));
    var time = TimeOfDay.fromDateTime(date);
    var yearly = existing?.repeatYearly ?? false;

    final result = await showDialog<_PersonalEvent>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: Text(existing == null ? 'رویداد جدید' : 'ویرایش رویداد'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: titleController,
                autofocus: true,
                textDirection: TextDirection.rtl,
                decoration: const InputDecoration(labelText: 'عنوان رویداد'),
              ),
              TextField(
                controller: noteController,
                textDirection: TextDirection.rtl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'توضیحات (اختیاری)'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                    helpText: 'تاریخ رویداد',
                  );
                  if (picked != null) refresh(() => date = DateTime(
                    picked.year, picked.month, picked.day, time.hour, time.minute,
                  ));
                },
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(jalaliLabel(date)),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showTimePicker(context: context, initialTime: time);
                  if (picked != null) refresh(() {
                    time = picked;
                    date = DateTime(date.year, date.month, date.day, time.hour, time.minute);
                  });
                },
                icon: const Icon(Icons.access_time),
                label: Text('ساعت: ${_clock(time)}'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: yearly,
                onChanged: (value) => refresh(() => yearly = value ?? false),
                title: const Text('تکرار هر سال'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('انصراف')),
            FilledButton(
              onPressed: () {
                final title = titleController.text.trim();
                if (title.isEmpty) return;
                Navigator.pop(dialogContext, _PersonalEvent(
                  id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
                  title: title,
                  note: noteController.text.trim(),
                  dateTime: date,
                  repeatYearly: yearly,
                ));
              },
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );
    titleController.dispose();
    noteController.dispose();
    if (result == null) return;
    setState(() {
      if (existing != null) _events.removeWhere((event) => event.id == existing.id);
      _events.add(result);
      _events.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    });
    await _save();
    await ReminderService.schedule(
      id: result.id,
      title: result.title,
      body: result.note,
      dateTime: result.dateTime,
      repeatYearly: result.repeatYearly,
    );
  }

  Future<void> _delete(_PersonalEvent event) async {
    setState(() => _events.removeWhere((item) => item.id == event.id));
    await _save();
    await ReminderService.cancel(event.id);
  }

  String _eventDate(DateTime date) =>
      '${jalaliLabel(date)}، ساعت ${_clock(TimeOfDay.fromDateTime(date))}';

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final upcoming = _events.where((event) =>
      event.repeatYearly ||
      event.dateTime.isAfter(now.subtract(const Duration(minutes: 1)))).toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('رویدادها و یادآورها')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _edit,
          icon: const Icon(Icons.add),
          label: const Text('رویداد جدید'),
        ),
        body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              children: [
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'قرارها، امتحان‌ها، تولدها، سالگردها و هر اتفاق مهمی را ثبت کن. برای زمان رویداد، اعلان یادآوری روی گوشی تنظیم می‌شود؛ نمایش اعلان به اجازه اعلان‌های دستگاه بستگی دارد.',
                      style: TextStyle(height: 1.8),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (upcoming.isEmpty)
                  const Card(child: Padding(
                    padding: EdgeInsets.all(22),
                    child: Text('هنوز رویدادی ثبت نکرده‌ای.', textAlign: TextAlign.center),
                  ))
                else
                  ...upcoming.map((event) => Card(
                    child: ListTile(
                      leading: CircleAvatar(child: Icon(event.repeatYearly ? Icons.cake_outlined : Icons.event_available_outlined)),
                      title: Text(event.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                      subtitle: Text('${_eventDate(event.dateTime)}'
                        '${event.note.isEmpty ? '' : '\n${event.note}'}'
                        '${event.repeatYearly ? '\nتکرار سالانه' : ''}'),
                      isThreeLine: event.note.isNotEmpty || event.repeatYearly,
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'edit') _edit(event);
                          if (value == 'delete') _delete(event);
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(value: 'edit', child: Text('ویرایش')),
                          PopupMenuItem(value: 'delete', child: Text('حذف')),
                        ],
                      ),
                    ),
                  )),
              ],
            ),
      ),
    );
  }
}
