import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'productivity_pages.dart';

void main() {
  runApp(const RooznegarApp());
}

class RooznegarApp extends StatefulWidget {
  const RooznegarApp({super.key});

  @override
  State<RooznegarApp> createState() => _RooznegarAppState();
}

class _RooznegarAppState extends State<RooznegarApp> {
  int _themeIndex = 0;
  double _fontScale = 1.0;
  String _fontFamily = 'default';
  bool _darkMode = false;
  bool _systemMode = false;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getInt('rooznegar.theme') ?? 0;
    final savedScale = preferences.getDouble('rooznegar.fontScale') ?? 1.0;
    final savedFontFamily = preferences.getString('rooznegar.fontFamily') ?? 'default';
    final savedDark = preferences.getBool('rooznegar.darkMode') ?? false;
    final savedSystem = preferences.getBool('rooznegar.systemMode') ?? false;
    if (mounted) setState(() {
      _themeIndex = saved.clamp(0, 4);
      _fontScale = savedScale.clamp(0.9, 1.2);
      _fontFamily = ['default', 'Vazirmatn', 'serif', 'sans-serif'].contains(savedFontFamily) ? savedFontFamily : 'default';
      _darkMode = savedDark;
      _systemMode = savedSystem;
    });
  }

  // پنج پوسته با هویت مشترک ایرانی: لاجورد، فیروزه و تأکید طلایی.
  static const List<ColorScheme> _themes = [
    ColorScheme.light(primary: Color(0xFF087F8C), secondary: Color(0xFFC49A52), surface: Color(0xFFF6FAF8)),
    ColorScheme.light(primary: Color(0xFF173B70), secondary: Color(0xFFD0AD68), surface: Color(0xFFF6F7FB)),
    ColorScheme.light(primary: Color(0xFF168C91), secondary: Color(0xFFC49A52), surface: Color(0xFFF3FAF8)),
    ColorScheme.light(primary: Color(0xFF3676A8), secondary: Color(0xFFC49A52), surface: Color(0xFFF4F8FC)),
    ColorScheme.light(primary: Color(0xFF26745B), secondary: Color(0xFFC49A52), surface: Color(0xFFF5F8F5)),
  ];

  Future<void> changeTheme(int index) async {
    setState(() => _themeIndex = index);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt('rooznegar.theme', index);
  }

  Future<void> changeFontScale(double value) async {
    setState(() => _fontScale = value);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setDouble('rooznegar.fontScale', value);
  }

  Future<void> changeFontFamily(String value) async {
    setState(() => _fontFamily = value);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('rooznegar.fontFamily', value);
  }

  Future<void> changeDarkMode(bool value) async {
    setState(() {
      _darkMode = value;
      _systemMode = false;
    });
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('rooznegar.darkMode', value);
    await preferences.setBool('rooznegar.systemMode', false);
  }

  Future<void> changeSystemMode(bool value) async {
    setState(() => _systemMode = value);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('rooznegar.systemMode', value);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'روزنگار',
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa', 'IR'),
      supportedLocales: const [
        Locale('fa', 'IR'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: _systemMode ? ThemeMode.system : (_darkMode ? ThemeMode.dark : ThemeMode.light),
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(textScaler: TextScaler.linear(_fontScale)),
          child: child ?? const SizedBox.shrink(),
        );
      },
      darkTheme: ThemeData(
        fontFamily: _fontFamily == 'default' ? 'Vazirmatn' : _fontFamily,
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _themes[_themeIndex].primary,
          secondary: _themes[_themeIndex].secondary,
          brightness: Brightness.dark,
          surface: const Color(0xFF111D2A),
        ),
        scaffoldBackgroundColor: const Color(0xFF101A26),
        appBarTheme: const AppBarTheme(
          centerTitle: false,
          backgroundColor: Color(0xFF111D2A),
          foregroundColor: Color(0xFFE9D4A0),
          elevation: 0,
          scrolledUnderElevation: 0,
          titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFFE9D4A0)),
        ),
        cardTheme: CardThemeData(
          elevation: 1,
          shadowColor: Colors.black26,
          color: const Color(0xFF1A2A3A),
          surfaceTintColor: Colors.transparent,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: const Color(0xFFD0AD68).withValues(alpha: 0.18)),
          ),
        ),
        dividerTheme: const DividerThemeData(color: Color(0x33D0AD68), thickness: 1),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF152333),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0x33D0AD68))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFD0AD68), width: 1.5)),
        ),
        navigationBarTheme: NavigationBarThemeData(
          height: 76,
          backgroundColor: const Color(0xFF111D2A),
          indicatorColor: _themes[_themeIndex].secondary.withValues(alpha: 0.18),
          labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w900 : FontWeight.w600,
            color: states.contains(WidgetState.selected) ? const Color(0xFFE9D4A0) : const Color(0xFF9BA9B7),
          )),
        ),
      ),
      theme: ThemeData(
        fontFamily: _fontFamily == 'default' ? 'Vazirmatn' : _fontFamily,
        useMaterial3: true,
        colorScheme: _themes[_themeIndex],
        scaffoldBackgroundColor: _themes[_themeIndex].surface,
        appBarTheme: AppBarTheme(
          centerTitle: false,
          backgroundColor: _themes[_themeIndex].surface,
          foregroundColor: _themes[_themeIndex].primary,
          elevation: 0,
          scrolledUnderElevation: 0,
          titleTextStyle: TextStyle(color: _themes[_themeIndex].primary, fontSize: 21, fontWeight: FontWeight.w900),
          iconTheme: IconThemeData(color: _themes[_themeIndex].primary),
        ),
        cardTheme: CardThemeData(
          elevation: 1,
          shadowColor: _themes[_themeIndex].primary.withValues(alpha: 0.07),
          color: Color.lerp(_themes[_themeIndex].surface, Colors.white, 0.78),
          surfaceTintColor: Colors.transparent,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: _themes[_themeIndex].secondary.withValues(alpha: 0.24)),
          ),
        ),
        dividerTheme: DividerThemeData(color: _themes[_themeIndex].secondary.withValues(alpha: 0.22), thickness: 1),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: _themes[_themeIndex].surface,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0x1C967B48))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: _themes[_themeIndex].primary, width: 1.5)),
        ),
        navigationBarTheme: NavigationBarThemeData(
          height: 76,
          backgroundColor: _themes[_themeIndex].surface,
          indicatorColor: _themes[_themeIndex].primary.withValues(alpha: 0.13),
          labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w900 : FontWeight.w600,
            color: states.contains(WidgetState.selected) ? _themes[_themeIndex].primary : const Color(0xFF827D72),
          )),
        ),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: _themes[_themeIndex].primary,
          foregroundColor: Colors.white,
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            textStyle: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ),
      home: MainScreen(
        themeIndex: _themeIndex,
        onThemeChanged: changeTheme,
        fontScale: _fontScale,
        onFontScaleChanged: changeFontScale,
        fontFamily: _fontFamily,
        onFontFamilyChanged: changeFontFamily,
        darkMode: _darkMode,
        onDarkModeChanged: changeDarkMode,
        systemMode: _systemMode,
        onSystemModeChanged: changeSystemMode,
      ),
    );
  }
}

class DailyTask {
  DailyTask(this.title, {this.done = false, this.category = ''});
  final String title;
  final String category;
  bool done;
}

class MainScreen extends StatefulWidget {
  const MainScreen({
    super.key,
    required this.themeIndex,
    required this.onThemeChanged,
    required this.fontScale,
    required this.onFontScaleChanged,
    required this.fontFamily,
    required this.onFontFamilyChanged,
    required this.darkMode,
    required this.onDarkModeChanged,
    required this.systemMode,
    required this.onSystemModeChanged,
  });

  final int themeIndex;
  final ValueChanged<int> onThemeChanged;
  final double fontScale;
  final ValueChanged<double> onFontScaleChanged;
  final String fontFamily;
  final ValueChanged<String> onFontFamilyChanged;
  final bool darkMode;
  final ValueChanged<bool> onDarkModeChanged;
  final bool systemMode;
  final ValueChanged<bool> onSystemModeChanged;

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  int _tab = 0;
  bool _hourlyMode = false;
  // فهرست روزانه عمداً خالی آغاز می‌شود؛ کاربر فقط کارهای خودش را وارد می‌کند.
  final List<DailyTask> _tasks = [];
  // کارهای هر روز به‌صورت جداگانه روی دستگاه ذخیره می‌شوند.
  bool _isLoadingTasks = true;
  String? _loadedTaskDate;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadTasks();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final now = DateTime.now();
      final today = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      if (_loadedTaskDate != today) {
        setState(() => _isLoadingTasks = true);
        _loadTasks();
      } else {
        setState(() {});
      }
    }
  }

  String get _tasksStorageKey {
    final now = DateTime.now();
    final date = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    return 'rooznegar.tasks.$date';
  }

  Future<void> _loadTasks() async {
    final now = DateTime.now();
    _loadedTaskDate = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    _tasks.clear();
    try {
      final preferences = await SharedPreferences.getInstance();
      final raw = preferences.getString(_tasksStorageKey);
      if (raw != null) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          _tasks
            ..clear()
            ..addAll(decoded.whereType<Map>().map((item) => DailyTask(
                  item['title']?.toString() ?? '',
                  done: item['done'] == true,
                  category: item['category']?.toString() ?? '',
                )).where((task) => task.title.isNotEmpty));
        }
      }
    } catch (_) {
      // If saved data is unreadable, keep the list empty rather than crash.
    }
    if (mounted) setState(() => _isLoadingTasks = false);
  }

  Future<void> _saveTasks() async {
    final preferences = await SharedPreferences.getInstance();
    final data = _tasks
        .map((task) => {'title': task.title, 'done': task.done, 'category': task.category})
        .toList();
    await preferences.setString(_tasksStorageKey, jsonEncode(data));
  }

  Future<void> _toggleTask(DailyTask task, bool? value) async {
    setState(() => task.done = value ?? false);
    await _saveTasks();
  }

  Future<void> _addTask() async {
    final titleController = TextEditingController();
    final categoryController = TextEditingController();
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('افزودن کار جدید'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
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
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('انصراف')),
          FilledButton(
            onPressed: () => Navigator.pop(context, {
              'title': titleController.text.trim(),
              'category': categoryController.text.trim(),
            }),
            child: const Text('ثبت'),
          ),
        ],
      ),
    );
    titleController.dispose();
    categoryController.dispose();
    final title = result?['title'] ?? '';
    if (title.isNotEmpty) {
      setState(() => _tasks.add(DailyTask(title, category: result?['category'] ?? '')));
      await _saveTasks();
    }
  }

  Future<void> _editTask(DailyTask task) async {
    final titleController = TextEditingController(text: task.title);
    final categoryController = TextEditingController(text: task.category);
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ویرایش کار'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: titleController, autofocus: true, textDirection: TextDirection.rtl,
            decoration: const InputDecoration(labelText: 'عنوان کار')),
          TextField(controller: categoryController, textDirection: TextDirection.rtl,
            decoration: const InputDecoration(labelText: 'دسته‌بندی (اختیاری)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(context, {
            'title': titleController.text.trim(),
            'category': categoryController.text.trim(),
          }), child: const Text('ذخیره')),
        ],
      ),
    );
    titleController.dispose();
    categoryController.dispose();
    if (result == null || (result['title'] ?? '').isEmpty) return;
    setState(() {
      final index = _tasks.indexOf(task);
      if (index >= 0) {
        _tasks[index] = DailyTask(
          result['title']!,
          done: task.done,
          category: result['category'] ?? '',
        );
      }
    });
    await _saveTasks();
  }

  Future<void> _deleteTask(DailyTask task) async {
    setState(() => _tasks.remove(task));
    await _saveTasks();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _homePage(),
      const CalendarPage(),
      _registerPage(),
      _reportsPage(),
      _morePage(),
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [Theme.of(context).colorScheme.primary, Theme.of(context).colorScheme.secondary],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.18), blurRadius: 10, offset: const Offset(0, 4))],
                ),
                child: const CustomPaint(painter: _RooznegarEmblemPainter(), size: Size(24, 24)),
              ),
              const SizedBox(width: 11),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('روزنگار', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.1, height: 1.1)),
                  Text('هر روز، یک قدم بهتر', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF8A806B))),
                ],
              ),
            ],
          ),
          actions: _tab == 0
              ? [
                  IconButton(tooltip: 'افزودن کار', onPressed: _addTask, icon: const Icon(Icons.add_circle_outline_rounded)),
                  const SizedBox(width: 5),
                ]
              : const [],
        ),
        body: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _TilePatternPainter(Theme.of(context).colorScheme.primary.withValues(alpha: 0.035)),
                  ),
                ),
              ),
              pages[_tab],
            ],
          ),
        ),
        floatingActionButton: _tab == 0
            ? FloatingActionButton.extended(
                onPressed: _addTask,
                icon: const Icon(Icons.add),
                label: const Text('کار جدید'),
              )
            : null,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (value) => setState(() => _tab = value),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'خانه'),
            NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month_rounded), label: 'تقویم'),
            NavigationDestination(icon: Icon(Icons.edit_note_outlined), selectedIcon: Icon(Icons.edit_note_rounded), label: 'ثبت'),
            NavigationDestination(icon: Icon(Icons.analytics_outlined), selectedIcon: Icon(Icons.analytics_rounded), label: 'گزارش‌ها'),
            NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view_rounded), label: 'بیشتر'),
          ],
        ),
      ),
    );
  }

  Widget _homePage() {
    final completed = _tasks.where((task) => task.done).length;
    final total = _tasks.length;
    final percent = total == 0 ? 0.0 : completed / total;
    final scheme = Theme.of(context).colorScheme;
    if (_isLoadingTasks) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        _homeWelcomeCard(scheme),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: CircleAvatar(backgroundColor: scheme.primary.withValues(alpha: 0.10), child: Icon(Icons.event_note, color: scheme.primary)),
            title: const Text('برنامه‌ریزی ساعتی', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('برنامه امروزت را ثبت کن یا برای هر روز دلخواه برنامه بساز.'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DailyPlanPage())),
          ),
        ),
        const SizedBox(height: 18),
        _wisdomCard(scheme),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(child: Text('کارهای امروز', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800))),
            Text('${_persianDigits('$completed از $total')} انجام‌شده', style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(20), border: Border.all(color: scheme.primary.withValues(alpha: 0.08))),
          child: Column(children: [
            Row(children: [
              Icon(Icons.insights_rounded, color: scheme.primary),
              const SizedBox(width: 8),
              const Expanded(child: Text('پیشرفت روزانه', style: TextStyle(fontWeight: FontWeight.w700))),
              Text('${_persianDigits('${(percent * 100).round()}')}٪', style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w800, fontSize: 17)),
            ]),
            const SizedBox(height: 12),
            ClipRRect(borderRadius: BorderRadius.circular(20), child: LinearProgressIndicator(value: percent, minHeight: 9, backgroundColor: scheme.primary.withValues(alpha: 0.09), color: scheme.primary)),
          ]),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(color: scheme.primary.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(16)),
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            style: ButtonStyle(visualDensity: VisualDensity.compact, textStyle: const WidgetStatePropertyAll(TextStyle(fontWeight: FontWeight.w700, fontSize: 12)), shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
            segments: const [
              ButtonSegment(value: false, label: Text('فهرست کارها'), icon: Icon(Icons.checklist_rounded, size: 18)),
              ButtonSegment(value: true, label: Text('برنامه ساعتی'), icon: Icon(Icons.schedule_rounded, size: 18)),
            ],
            selected: {_hourlyMode},
            onSelectionChanged: (value) => setState(() => _hourlyMode = value.first),
          ),
        ),
        const SizedBox(height: 12),
        if (_hourlyMode)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(children: [
                Icon(Icons.schedule_rounded, size: 38, color: scheme.primary),
                const SizedBox(height: 8),
                const Text('برنامه‌ریزی ساعتی', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 6),
                const Text('برای روز دلخواهت برنامه ساعتی ثبت و مرور کن.', textAlign: TextAlign.center),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DailyPlanPage())),
                  icon: const Icon(Icons.edit_calendar_outlined),
                  label: const Text('مدیریت برنامه روز'),
                ),
              ]),
            ),
          )
        else if (_tasks.isEmpty)
          _emptyPanel(scheme, icon: Icons.edit_calendar_rounded, title: 'هنوز کاری ثبت نشده است', message: 'فهرست امروزت را با کارهایی که خودت انتخاب می‌کنی بساز.', actionLabel: 'افزودن اولین کار', onAction: _addTask)
        else
          ..._tasks.map((task) => Container(
            margin: const EdgeInsets.only(bottom: 9),
            decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16), border: Border.all(color: task.done ? scheme.primary.withValues(alpha: 0.18) : Theme.of(context).dividerColor.withValues(alpha: 0.3))),
            child: CheckboxListTile(
              value: task.done,
              onChanged: (value) => _toggleTask(task, value),
              title: Text(task.title, style: TextStyle(fontWeight: FontWeight.w600, decoration: task.done ? TextDecoration.lineThrough : null, color: task.done ? Colors.grey : null)),
              subtitle: task.category.isEmpty ? null : Text(task.category),
              secondary: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') _editTask(task);
                  if (value == 'delete') _deleteTask(task);
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('ویرایش')),
                  PopupMenuItem(value: 'delete', child: Text('حذف')),
                ],
              ),
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: scheme.primary,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            ),
          )),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: scheme.primary.withValues(alpha: 0.055), borderRadius: BorderRadius.circular(18)),
          child: Row(children: [
            Icon(Icons.auto_graph_rounded, color: scheme.primary, size: 27),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('گزارش عملکرد امروز', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(total == 0 ? 'پس از ثبت کارها، روند پیشرفت اینجا نمایش داده می‌شود.' : '${_persianDigits('$completed')} کار از ${_persianDigits('$total')} کار انجام شده است.', style: TextStyle(color: Colors.grey.shade700, height: 1.6)),
            ])),
            Icon(Icons.chevron_left_rounded, color: scheme.primary),
          ]),
        ),
      ],
    );
  }

  Widget _homeWelcomeCard(ColorScheme scheme) {
    return Container(
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [scheme.primary, scheme.secondary]),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFFFE6A6).withValues(alpha: 0.42), width: 1.1),
        boxShadow: [
          BoxShadow(color: scheme.primary.withValues(alpha: 0.22), blurRadius: 22, offset: const Offset(0, 10)),
          BoxShadow(color: Colors.black.withValues(alpha: 0.035), blurRadius: 4, offset: const Offset(0, 2)),
        ],
      ),
      child: Stack(children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _TilePatternPainter(Colors.white.withValues(alpha: 0.12)),
            ),
          ),
        ),
        Positioned(left: -20, top: -34, child: Icon(Icons.mosque_rounded, size: 150, color: Colors.white.withValues(alpha: 0.10))),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.wb_sunny_outlined, color: Color(0xFFFFE6A6), size: 20),
            const SizedBox(width: 8),
            Text('هر روز، یک قدم بهتر', style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 13, fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 15),
          const Text('سلام، روزت بخیر', style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Text(_todayLabel(), style: TextStyle(color: Colors.white.withValues(alpha: 0.88), fontSize: 12)),
          const SizedBox(height: 18),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.22)),
          const SizedBox(height: 12),
          Row(children: [
            const Icon(Icons.spa_outlined, color: Color(0xFFFFE6A6), size: 19),
            const SizedBox(width: 8),
            Text('برای امروزت با آرامش برنامه‌ریزی کن', style: TextStyle(color: Colors.white.withValues(alpha: 0.94), fontSize: 12, fontWeight: FontWeight.w600)),
          ]),
        ]),
      ]),
    );
  }

  Widget _wisdomCard(ColorScheme scheme) {
    return Container(
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Theme.of(context).cardColor, Color.lerp(Theme.of(context).cardColor, scheme.secondary, 0.055)!],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: scheme.secondary.withValues(alpha: 0.48), width: 1.1),
        boxShadow: [BoxShadow(color: scheme.secondary.withValues(alpha: 0.07), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Stack(children: [
        Positioned(
          left: -12,
          bottom: -18,
          child: Icon(Icons.local_florist_outlined, size: 92, color: scheme.secondary.withValues(alpha: 0.075)),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [scheme.secondary.withValues(alpha: 0.28), scheme.secondary.withValues(alpha: 0.10)]),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: scheme.secondary.withValues(alpha: 0.25)),
              ),
              child: Icon(Icons.auto_awesome_rounded, color: scheme.secondary),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text('حکمت روز', style: TextStyle(fontWeight: FontWeight.w900, color: scheme.primary))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(color: scheme.secondary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
              child: Text('حکمت ۸۱', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: scheme.secondary)),
            ),
          ]),
          const SizedBox(height: 16),
          Center(child: Text(
            'قِيمَةُ كُلِّ امْرِئٍ مَا يُحْسِنُهُ',
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: TextStyle(fontSize: 22, height: 2.0, fontWeight: FontWeight.w800, color: scheme.onSurface),
          )),
          const SizedBox(height: 7),
          Center(child: Container(width: 54, height: 2, decoration: BoxDecoration(color: scheme.secondary.withValues(alpha: 0.65), borderRadius: BorderRadius.circular(4)))),
          const SizedBox(height: 10),
          Text('معیار ارزش انسان، کاری است که آن را به‌خوبی انجام می‌دهد.',
            textAlign: TextAlign.center,
            style: TextStyle(height: 1.9, fontSize: 13, color: scheme.onSurface)),
        ]),
      ]),
    );
  }

  Widget _emptyPanel(ColorScheme scheme, {required IconData icon, required String title, required String message, required String actionLabel, required VoidCallback onAction}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(20), border: Border.all(color: scheme.primary.withValues(alpha: 0.10))),
      child: Column(children: [
        Container(width: 68, height: 68, decoration: BoxDecoration(color: scheme.primary.withValues(alpha: 0.08), shape: BoxShape.circle), child: Icon(icon, size: 32, color: scheme.primary)),
        const SizedBox(height: 14),
        Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 7),
        Text(message, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade600, height: 1.8, fontSize: 12)),
        const SizedBox(height: 14),
        OutlinedButton.icon(onPressed: onAction, icon: const Icon(Icons.add_rounded, size: 18), label: Text(actionLabel)),
      ]),
    );
  }

  String _persianDigits(String value) {
    const english = '0123456789';
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    for (var i = 0; i < english.length; i++) {
      value = value.replaceAll(english[i], persian[i]);
    }
    return value;
  }

  Widget _registerPage() {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: scheme.primaryContainer,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: scheme.onPrimaryContainer.withValues(alpha: 0.10),
                child: Icon(Icons.timer_rounded, color: scheme.onPrimaryContainer, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('ثبت فعالیت‌های روزانه', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: scheme.onPrimaryContainer)),
                const SizedBox(height: 5),
                Text('زمان واقعی کارهایت را با تایمر یا ثبت دستی نگه دار.', style: TextStyle(height: 1.6, color: scheme.onPrimaryContainer.withValues(alpha: 0.82))),
              ])),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.timer_outlined)),
            title: const Text('ثبت زمان واقعی فعالیت‌ها', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('شروع و توقف تایمر، یا وارد کردن ساعت شروع و پایان به‌صورت دستی.'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ActivityLogPage())),
          ),
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ActivityLogPage())),
          icon: const Icon(Icons.play_circle_outline),
          label: const Text('ورود به گزارش عملکرد امروز'),
        ),
      ],
    );
  }

  Widget _reportsPage() {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: scheme.primaryContainer,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: scheme.onPrimaryContainer.withValues(alpha: 0.10),
                child: Icon(Icons.auto_graph_rounded, color: scheme.onPrimaryContainer, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('گزارش و مرور پیشرفت', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: scheme.onPrimaryContainer)),
                const SizedBox(height: 5),
                Text('نگاهی به زمان‌های ثبت‌شده و روند فعالیت‌هایت داشته باش.', style: TextStyle(height: 1.6, color: scheme.onPrimaryContainer.withValues(alpha: 0.82))),
              ])),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.today_outlined)),
            title: const Text('گزارش عملکرد امروز', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('فعالیت‌ها، تایمر و مجموع زمان دسته‌بندی‌ها'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ActivityLogPage())),
          ),
        ),
        Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.insights_outlined)),
            title: const Text('گزارش هفتگی و ماهانه', style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('جمع زمان فعالیت‌های ثبت‌شده در این دستگاه'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsOverviewPage())),
          ),
        ),
      ],
    );
  }

  Future<void> _createBackup() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final data = <String, dynamic>{};
      for (final key in preferences.getKeys().where((key) => key.startsWith('rooznegar.'))) {
        data[key] = preferences.get(key);
      }
      final backup = jsonEncode({
        'app': 'rooznegar',
        'version': 1,
        'createdAt': DateTime.now().toIso8601String(),
        'data': data,
      });
      await Clipboard.setData(ClipboardData(text: backup));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('نسخه پشتیبان در کلیپ‌بورد کپی شد؛ آن را در جای امنی نگه دار.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تهیه نسخه پشتیبان انجام نشد.')),
        );
      }
    }
  }

  Future<void> _restoreBackup() async {
    final controller = TextEditingController();
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('بازیابی نسخه پشتیبان'),
        content: SizedBox(
          width: 520,
          child: TextField(
            controller: controller,
            minLines: 5,
            maxLines: 9,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(
              hintText: 'متن نسخه پشتیبان را اینجا جای‌گذاری کن',
              alignLabelWithHint: true,
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('بررسی و بازیابی')),
        ],
      ),
    );
    final raw = controller.text.trim();
    controller.dispose();
    if (approved != true || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map ||
          decoded['app'] != 'rooznegar' ||
          decoded['version'] != 1 ||
          decoded['data'] is! Map) {
        throw const FormatException('Invalid or unsupported Rooznegar backup');
      }
      final data = decoded['data'] as Map;
      final preferences = await SharedPreferences.getInstance();
      var restored = 0;
      for (final entry in data.entries) {
        final key = entry.key.toString();
        final value = entry.value;
        if (!key.startsWith('rooznegar.')) continue;
        if (value is String) {
          await preferences.setString(key, value);
        } else if (value is bool) {
          await preferences.setBool(key, value);
        } else if (value is int) {
          await preferences.setInt(key, value);
        } else if (value is double) {
          await preferences.setDouble(key, value);
        } else if (value is List && value.every((item) => item is String)) {
          await preferences.setStringList(key, value.cast<String>());
        } else {
          continue;
        }
        restored++;
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${_persianDigits('$restored')} مورد بازیابی شد. برای اعمال همه تنظیمات، برنامه را یک‌بار ببند و باز کن.')),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('فایل پشتیبان معتبر نیست یا ساختار آن شناخته نشد.')),
        );
      }
    }
  }

  Widget _morePage() {
    const names = ['فیروزه ایرانی', 'لاجوردی سلطنتی', 'نگار فیروزه‌ای', 'آسمان ایرانی', 'زمرد ایرانی'];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('تنظیمات و امکانات', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.category_outlined),
            title: const Text('مدیریت دسته‌بندی‌ها'),
            subtitle: const Text('ساخت و حذف دسته‌بندی‌های دلخواه'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CategoryManagerPage())),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: const Text('رویدادها و یادآورها'),
            subtitle: const Text('ثبت جلسه، امتحان، تولد، سالگرد و اتفاق‌های آینده'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PersonalEventsPage())),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.backup_outlined),
              title: const Text('تهیه نسخه پشتیبان'),
              subtitle: const Text('کپی اطلاعات و تنظیمات روزنگار برای نگهداری امن'),
              onTap: _createBackup,
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            ListTile(
              leading: const Icon(Icons.restore_outlined),
              title: const Text('بازیابی نسخه پشتیبان'),
              subtitle: const Text('بازگردانی اطلاعات از متن نسخه پشتیبان'),
              onTap: _restoreBackup,
            ),
          ]),
        ),
        const Divider(height: 28),
        Text('نمایش برنامه', style: Theme.of(context).textTheme.titleMedium),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.settings_suggest_outlined),
          title: const Text('مطابق تنظیمات دستگاه'),
          subtitle: const Text('تغییر خودکار بین حالت روشن و تیره'),
          value: widget.systemMode,
          onChanged: widget.onSystemModeChanged,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.dark_mode_outlined),
          title: const Text('حالت تیره'),
          value: widget.darkMode,
          onChanged: widget.systemMode ? null : widget.onDarkModeChanged,
        ),
        const SizedBox(height: 8),
        Row(children: [
          const Icon(Icons.text_fields),
          const SizedBox(width: 10),
          const Expanded(child: Text('اندازه نوشته‌ها')),
          Text('${(widget.fontScale * 100).round()}٪'),
        ]),
        Slider(
          min: 0.9,
          max: 1.2,
          divisions: 6,
          value: widget.fontScale,
          label: '${(widget.fontScale * 100).round()}٪',
          onChanged: widget.onFontScaleChanged,
        ),
        const SizedBox(height: 8),
        Text('نوع قلم', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          value: widget.fontFamily,
          decoration: const InputDecoration(
            labelText: 'قلم برنامه',
            helperText: 'وزیرمتن به‌صورت همراه برنامه نصب می‌شود و به قلم گوشی وابسته نیست.',
          ),
          items: const [
            DropdownMenuItem(value: 'default', child: Text('وزیرمتن (پیشنهادی)')),
            DropdownMenuItem(value: 'serif', child: Text('سریف دستگاه')),
            DropdownMenuItem(value: 'sans-serif', child: Text('بدون سریف دستگاه')),
          ],
          onChanged: (value) {
            if (value != null) widget.onFontFamilyChanged(value);
          },
        ),
        const SizedBox(height: 14),
        Text('انتخاب پوسته', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ...List.generate(names.length, (index) {
          const accents = [
            Color(0xFF087F8C),
            Color(0xFF173B70),
            Color(0xFF168C91),
            Color(0xFF3676A8),
            Color(0xFF26745B),
          ];
          final selected = widget.themeIndex == index;
          return Card(
            margin: const EdgeInsets.only(bottom: 7),
            child: RadioListTile<int>(
              value: index,
              groupValue: widget.themeIndex,
              onChanged: (value) {
                if (value != null) widget.onThemeChanged(value);
              },
              secondary: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [accents[index], Color.lerp(accents[index], Colors.white, .42)!],
                  ),
                  border: Border.all(color: accents[index].withValues(alpha: .25)),
                ),
                child: const Icon(Icons.auto_awesome, color: Color(0xFFFFE9B2), size: 17),
              ),
              title: Text(names[index], style: TextStyle(fontWeight: selected ? FontWeight.w900 : FontWeight.w600)),
              subtitle: Text(selected ? 'پوستهٔ فعال' : 'انتخاب این ترکیب رنگ'),
              dense: true,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            ),
          );
        }),
      ],
    );
  }

  String _todayLabel() {
    final now = DateTime.now();
    return 'امروز: ${jalaliLabel(now)} • ${hijriLabel(now)}';
  }
}

class _RooznegarEmblemPainter extends CustomPainter {
  const _RooznegarEmblemPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final gold = Paint()
      ..color = const Color(0xFFFFE9B2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = const Color(0xFFFFE9B2);

    final arch = Path()
      ..moveTo(size.width * .19, size.height * .83)
      ..lineTo(size.width * .19, size.height * .43)
      ..quadraticBezierTo(size.width * .50, size.height * -.03, size.width * .81, size.height * .43)
      ..lineTo(size.width * .81, size.height * .83);
    canvas.drawPath(arch, gold);

    // A flowing Persian-inspired "ر" monogram, framed by an architectural arch.
    final calligraphy = Path()
      ..moveTo(size.width * .70, size.height * .35)
      ..cubicTo(size.width * .66, size.height * .48, size.width * .54, size.height * .56, size.width * .39, size.height * .61)
      ..cubicTo(size.width * .48, size.height * .62, size.width * .62, size.height * .60, size.width * .69, size.height * .66)
      ..cubicTo(size.width * .77, size.height * .73, size.width * .68, size.height * .83, size.width * .54, size.height * .82)
      ..cubicTo(size.width * .43, size.height * .81, size.width * .34, size.height * .76, size.width * .29, size.height * .70);
    canvas.drawPath(calligraphy, Paint()
      ..color = const Color(0xFFFFE9B2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round);
    canvas.drawCircle(Offset(size.width * .71, size.height * .27), size.width * .035, fill);
    canvas.drawCircle(Offset(size.width * .29, size.height * .70), size.width * .022, fill);
  }

  @override
  bool shouldRepaint(covariant _RooznegarEmblemPainter oldDelegate) => false;
}

class _TilePatternPainter extends CustomPainter {
  const _TilePatternPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 1;
    const step = 44.0;
    for (double y = 18; y < size.height + step; y += step) {
      for (double x = 18; x < size.width + step; x += step) {
        final path = Path()
          ..moveTo(x, y - 9)
          ..lineTo(x + 9, y)
          ..lineTo(x, y + 9)
          ..lineTo(x - 9, y)
          ..close();
        canvas.drawPath(path, paint);
        canvas.drawCircle(Offset(x, y), 2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TilePatternPainter oldDelegate) => oldDelegate.color != color;
}

class SimplePage extends StatelessWidget {
  const SimplePage({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
