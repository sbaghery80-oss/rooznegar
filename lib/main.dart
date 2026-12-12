import 'package:flutter/material.dart';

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

  static const List<ColorScheme> _themes = [
    ColorScheme.light(
      primary: Color(0xFF087F8C),
      secondary: Color(0xFF45B7B0),
      surface: Color(0xFFF4FAF9),
    ),
    ColorScheme.light(
      primary: Color(0xFF173B70),
      secondary: Color(0xFFC5A45D),
      surface: Color(0xFFF5F7FC),
    ),
    ColorScheme.light(
      primary: Color(0xFF168C91),
      secondary: Color(0xFF78C9C1),
      surface: Color(0xFFF1FAF8),
    ),
    ColorScheme.light(
      primary: Color(0xFF3676A8),
      secondary: Color(0xFF8CB8D8),
      surface: Color(0xFFF4F8FC),
    ),
    ColorScheme.light(
      primary: Color(0xFF26745B),
      secondary: Color(0xFFB79A55),
      surface: Color(0xFFF4F8F5),
    ),
  ];

  void changeTheme(int index) => setState(() => _themeIndex = index);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'روزنگار',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: _themes[_themeIndex],
        scaffoldBackgroundColor: _themes[_themeIndex].surface,
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(centerTitle: true),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0x14000000)),
          ),
        ),
      ),
      home: MainScreen(
        themeIndex: _themeIndex,
        onThemeChanged: changeTheme,
      ),
    );
  }
}

class DailyTask {
  DailyTask(this.title, {this.done = false});
  final String title;
  bool done;
}

class MainScreen extends StatefulWidget {
  const MainScreen({
    super.key,
    required this.themeIndex,
    required this.onThemeChanged,
  });

  final int themeIndex;
  final ValueChanged<int> onThemeChanged;

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _tab = 0;
  bool _hourlyMode = false;
  // فهرست روزانه عمداً خالی آغاز می‌شود؛ کاربر فقط کارهای خودش را وارد می‌کند.
  final List<DailyTask> _tasks = [];

  Future<void> _addTask() async {
    final controller = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('افزودن کار جدید'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textDirection: TextDirection.rtl,
          decoration: const InputDecoration(hintText: 'عنوان کار را بنویسید'),
          onSubmitted: (value) => Navigator.pop(context, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('ثبت'),
          ),
        ],
      ),
    );
    if (title != null && title.trim().isNotEmpty) {
      setState(() => _tasks.add(DailyTask(title.trim())));
    }
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _homePage(),
      const SimplePage(
        icon: Icons.calendar_month_outlined,
        title: 'تقویم',
        message: 'در نسخه بعدی، تقویم شمسی و قمری و پرونده هر روز اضافه می‌شود.',
      ),
      _registerPage(),
      _reportsPage(),
      _morePage(),
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('روزنگار', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.2)),
          actions: [
            IconButton(
              tooltip: 'افزودن کار',
              onPressed: _addTask,
              icon: const Icon(Icons.add_circle_outline),
            ),
          ],
        ),
        body: SafeArea(child: pages[_tab]),
        floatingActionButton: _tab == 0 || _tab == 2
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
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'خانه'),
            NavigationDestination(icon: Icon(Icons.calendar_month_outlined), label: 'تقویم'),
            NavigationDestination(icon: Icon(Icons.edit_note), label: 'ثبت'),
            NavigationDestination(icon: Icon(Icons.analytics_outlined), label: 'گزارش‌ها'),
            NavigationDestination(icon: Icon(Icons.more_horiz), label: 'بیشتر'),
          ],
        ),
      ),
    );
  }

  Widget _homePage() {
    final completed = _tasks.where((task) => task.done).length;
    final percent = _tasks.isEmpty ? 0 : completed / _tasks.length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                Theme.of(context).colorScheme.primary,
                Theme.of(context).colorScheme.secondary,
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.18),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('هر روز، یک قدم بهتر',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 8),
              const Text('سلام، روزت بخیر',
                  style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(_todayLabel(),
                  style: const TextStyle(color: Colors.white, fontSize: 12)),
              const SizedBox(height: 14),
              const Align(
                alignment: Alignment.centerLeft,
                child: Icon(Icons.auto_awesome_rounded, color: Color(0xFFFFE3A0), size: 30),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Row(
                  children: [
                    Icon(Icons.auto_awesome, color: Color(0xFFC39A3B)),
                    SizedBox(width: 8),
                    Text('حکمت روز', style: TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
                SizedBox(height: 12),
                Text(
                  'قِيمَةُ كُلِّ امْرِئٍ مَا يُحْسِنُهُ',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, height: 1.8, fontWeight: FontWeight.w600),
                ),
                SizedBox(height: 8),
                Text(
                  'ارزش هر انسانی به اندازه چیزی است که آن را نیکو انجام می‌دهد.',
                  style: TextStyle(height: 1.8),
                ),
                SizedBox(height: 6),
                Text('نهج‌البلاغه؛ انتساب و شماره‌گذاری نیازمند تطبیق با نسخه منتخب است.',
                    style: TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('کارهای امروز', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            Text('${(percent * 100).round()}٪ انجام‌شده'),
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: percent.toDouble(), minHeight: 7, borderRadius: BorderRadius.circular(8)),
        const SizedBox(height: 8),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('فهرست کارها'), icon: Icon(Icons.checklist)),
            ButtonSegment(value: true, label: Text('برنامه ساعتی'), icon: Icon(Icons.schedule)),
          ],
          selected: {_hourlyMode},
          onSelectionChanged: (value) => setState(() => _hourlyMode = value.first),
        ),
        const SizedBox(height: 10),
        if (_hourlyMode)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('نمای برنامه ساعتی در مرحله بعد تکمیل می‌شود. فعلاً می‌توانی کارها را در فهرست ثبت کنی.'),
            ),
          )
        else if (_tasks.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 18),
              child: Column(
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.edit_calendar_rounded,
                        size: 36, color: Theme.of(context).colorScheme.primary),
                  ),
                  const SizedBox(height: 14),
                  const Text('هنوز کاری ثبت نشده است',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 6),
                  Text('برای شروع، کارهای موردنظرت را خودت اضافه کن.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade600, height: 1.7)),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: _addTask,
                    icon: const Icon(Icons.add),
                    label: const Text('افزودن اولین کار'),
                  ),
                ],
              ),
            ),
          )
        else
          ..._tasks.asMap().entries.map((entry) {
            final task = entry.value;
            return Card(
              child: CheckboxListTile(
                value: task.done,
                onChanged: (value) => setState(() => task.done = value ?? false),
                title: Text(
                  task.title,
                  style: TextStyle(
                    decoration: task.done ? TextDecoration.lineThrough : null,
                    color: task.done ? Colors.grey : null,
                  ),
                ),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            );
          }),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.insights_outlined),
            title: const Text('گزارش عملکرد امروز'),
            subtitle: Text('$completed کار از ${_tasks.length} کار انجام شده است.'),
          ),
        ),
      ],
    );
  }

  Widget _registerPage() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('ثبت فعالیت واقعی', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text('در نسخه بعدی، ثبت ساعت شروع و پایان و تایمر فعالیت به این بخش افزوده می‌شود.'),
          ),
        ),
        FilledButton.icon(
          onPressed: _addTask,
          icon: const Icon(Icons.add),
          label: const Text('افزودن کار به فهرست امروز'),
        ),
      ],
    );
  }

  Widget _reportsPage() {
    final completed = _tasks.where((task) => task.done).length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('گزارش عملکرد', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        Card(child: ListTile(leading: const Icon(Icons.today), title: const Text('گزارش امروز'), subtitle: Text('$completed از ${_tasks.length} کار انجام شده است.'))),
        const Card(child: ListTile(leading: Icon(Icons.date_range), title: Text('گزارش هفتگی'), subtitle: Text('پس از اضافه شدن ذخیره‌سازی اطلاعات فعال می‌شود.'))),
        const Card(child: ListTile(leading: Icon(Icons.calendar_view_month), title: Text('گزارش ماهانه'), subtitle: Text('پس از اضافه شدن ذخیره‌سازی اطلاعات فعال می‌شود.'))),
      ],
    );
  }

  Widget _morePage() {
    const names = ['فیروزه ایرانی', 'لاجوردی سلطنتی', 'نگار فیروزه‌ای', 'آسمان ایرانی', 'زمرد ایرانی'];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('تنظیمات و امکانات', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        const Card(child: ListTile(leading: Icon(Icons.category_outlined), title: Text('مدیریت دسته‌بندی‌ها'), subtitle: Text('در نسخه بعدی اضافه می‌شود.'))),
        const Card(child: ListTile(leading: Icon(Icons.bookmark_outline), title: Text('آرشیو حکمت‌ها و علاقه‌مندی‌ها'), subtitle: Text('در نسخه بعدی اضافه می‌شود.'))),
        const Card(child: ListTile(leading: Icon(Icons.notifications_outlined), title: Text('یادآورها و مناسبت‌ها'), subtitle: Text('در نسخه بعدی اضافه می‌شود.'))),
        const SizedBox(height: 8),
        Text('انتخاب پوسته', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ...List.generate(names.length, (index) => RadioListTile<int>(
          value: index,
          groupValue: widget.themeIndex,
          title: Text(names[index]),
          onChanged: (value) {
            if (value != null) widget.onThemeChanged(value);
          },
        )),
      ],
    );
  }

  String _todayLabel() {
    final now = DateTime.now();
    return 'تاریخ میلادی دستگاه: ${now.year}/${now.month.toString().padLeft(2, '0')}/${now.day.toString().padLeft(2, '0')}';
  }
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
