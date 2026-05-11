import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'widgets/time_input_picker.dart';
import 'widgets/summary_charts_page.dart';

void main() {
  runApp(const TimecardApp());
}

// ─── THEME ───────────────────────────────────────────────────────────────────

class TimecardApp extends StatelessWidget {
  const TimecardApp({super.key});

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF1D9E75);
    return MaterialApp(
      title: 'Ore Lavorate',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: green,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: green,
        brightness: Brightness.dark,
      ),
      themeMode: ThemeMode.system,
      home: const HomePage(),
    );
  }
}

// ─── DATA LAYER ──────────────────────────────────────────────────────────────

class AppData extends ChangeNotifier {
  double hourlyRate = 0;
  Map<String, double> hoursData = {};

  static AppData? _instance;
  static AppData get instance => _instance ??= AppData();

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    hourlyRate = prefs.getDouble('hourly_rate') ?? 0;
    final raw = prefs.getString('hours_data');
    if (raw != null) {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      hoursData = decoded.map((k, v) => MapEntry(k, (v as num).toDouble()));
    }
    notifyListeners();
  }

  Future<void> saveRate(double rate) async {
    hourlyRate = rate;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('hourly_rate', rate);
    notifyListeners();
  }

  Future<void> saveHours(String key, double hours) async {
    hoursData[key] = hours;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('hours_data', jsonEncode(hoursData));
    notifyListeners();
  }

  String dayKey(DateTime weekMonday, int dayIndex) {
    final d = weekMonday.add(Duration(days: dayIndex));
    return DateFormat('yyyy-MM-dd').format(d);
  }

  double weekTotal(DateTime monday) {
    double t = 0;
    for (int i = 0; i < 7; i++) {
      t += hoursData[dayKey(monday, i)] ?? 0;
    }
    return t;
  }

  /// Converte hoursData in List<DayEntry> per SummaryChartsPage
  List<DayEntry> get allEntries {
    return hoursData.entries.map((e) {
      final date = DateTime.tryParse(e.key) ?? DateTime.now();
      return DayEntry(date: date, hours: e.value, hourlyRate: hourlyRate);
    }).toList();
  }
}

// ─── HELPERS ─────────────────────────────────────────────────────────────────

DateTime getMonday(int weekOffset) {
  final now = DateTime.now();
  final weekday = now.weekday; // 1=Mon … 7=Sun
  final monday = now.subtract(Duration(days: weekday - 1));
  return DateTime(monday.year, monday.month, monday.day)
      .add(Duration(days: weekOffset * 7));
}

String fmtMoney(double v) =>
    NumberFormat.currency(locale: 'it_IT', symbol: '€').format(v);

String fmtH(double h) =>
    h % 1 == 0 ? '${h.toInt()}h' : '${h.toStringAsFixed(1)}h';

// ─── HOME ─────────────────────────────────────────────────────────────────────

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;
  int _weekOffset = 0;
  final _data = AppData.instance;

  @override
  void initState() {
    super.initState();
    _data.load();
  }

  void _onWeekChange(int delta) => setState(() => _weekOffset += delta);

  @override
  Widget build(BuildContext context) {
    final monday = getMonday(_weekOffset);
    return ListenableBuilder(
      listenable: _data,
      builder: (context, _) {
        return Scaffold(
          body: IndexedStack(
            index: _tab,
            children: [
              WeekPage(monday: monday, data: _data, onWeekChange: _onWeekChange),
              SummaryPage(monday: monday, data: _data, onWeekChange: _onWeekChange),
              SettingsPage(data: _data),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.calendar_view_week_outlined),
                selectedIcon: Icon(Icons.calendar_view_week),
                label: 'Settimana',
              ),
              NavigationDestination(
                icon: Icon(Icons.bar_chart_outlined),
                selectedIcon: Icon(Icons.bar_chart),
                label: 'Riepilogo',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: 'Impostazioni',
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─── WEEK PAGE ────────────────────────────────────────────────────────────────

class WeekPage extends StatelessWidget {
  final DateTime monday;
  final AppData data;
  final void Function(int) onWeekChange;

  const WeekPage({
    super.key,
    required this.monday,
    required this.data,
    required this.onWeekChange,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final totalH = data.weekTotal(monday);
    final totalM = data.hourlyRate > 0 ? totalH * data.hourlyRate : null;
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);

    final int offset = monday
        .difference(getMonday(0))
        .inDays ~/
        7;
    final weekLabel = offset == 0
        ? 'Questa settimana'
        : offset == -1
            ? 'Settimana scorsa'
            : '${DateFormat('dd/MM').format(monday)} – '
                '${DateFormat('dd/MM').format(monday.add(const Duration(days: 6)))}';

    return CustomScrollView(
      slivers: [
        SliverAppBar.large(
          title: const Text('Ore Lavorate'),
          flexibleSpace: FlexibleSpaceBar(
            collapseMode: CollapseMode.pin,
            background: Align(
              alignment: Alignment.bottomLeft,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 56),
                child: Text(
                  data.hourlyRate > 0
                      ? 'Paga: ${fmtMoney(data.hourlyRate)}/h'
                      : 'Paga oraria non impostata',
                  style: TextStyle(
                    fontSize: 13,
                    color: colors.onSurface.withOpacity(0.5),
                  ),
                ),
              ),
            ),
          ),
        ),

        // Week navigation
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                IconButton.outlined(
                  onPressed: () => onWeekChange(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    weekLabel,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                ),
                IconButton.outlined(
                  onPressed: () => onWeekChange(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
        ),

        // Summary cards
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                _StatCard(
                  label: 'Ore totali',
                  value: fmtH(totalH),
                  icon: Icons.access_time_rounded,
                ),
                const SizedBox(width: 12),
                _StatCard(
                  label: 'Guadagno',
                  value: totalM != null ? fmtMoney(totalM) : '—',
                  icon: Icons.euro_rounded,
                  highlight: true,
                ),
              ],
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 8)),

        // Day cards
        SliverList.builder(
          itemCount: 7,
          itemBuilder: (context, i) {
            final day = monday.add(Duration(days: i));
            final isToday = day == todayOnly;
            final key = data.dayKey(monday, i);
            final hours = data.hoursData[key] ?? 0;
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: DayCard(
                key: ValueKey(key),
                day: day,
                isToday: isToday,
                hours: hours,
                hourlyRate: data.hourlyRate,
                onChanged: (h) => data.saveHours(key, h),
              ),
            );
          },
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 16)),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool highlight;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final bg = highlight ? colors.primaryContainer : colors.surfaceContainerHighest;
    final fg = highlight ? colors.onPrimaryContainer : colors.onSurface;
    final fgMuted = highlight
        ? colors.onPrimaryContainer.withOpacity(0.7)
        : colors.onSurface.withOpacity(0.6);

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: fgMuted),
                const SizedBox(width: 4),
                Text(label, style: TextStyle(fontSize: 12, color: fgMuted)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── DAY CARD ─────────────────────────────────────────────────────────────────

class DayCard extends StatefulWidget {
  final DateTime day;
  final bool isToday;
  final double hours;
  final double hourlyRate;
  final void Function(double) onChanged;

  const DayCard({
    super.key,
    required this.day,
    required this.isToday,
    required this.hours,
    required this.hourlyRate,
    required this.onChanged,
  });

  @override
  State<DayCard> createState() => _DayCardState();
}

class _DayCardState extends State<DayCard> {
  final _days = ['Lunedì','Martedì','Mercoledì','Giovedì','Venerdì','Sabato','Domenica'];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final earn = widget.hourlyRate > 0 && widget.hours > 0
        ? fmtMoney(widget.hours * widget.hourlyRate)
        : widget.hours > 0
            ? fmtH(widget.hours)
            : '—';

    final dayName = _days[widget.day.weekday - 1];
    final dateStr = DateFormat('dd/MM').format(widget.day);

    // Formatta le ore come "8h 30min"
    final hInt = widget.hours.floor();
    final mInt = ((widget.hours - hInt) * 60).round();
    final hoursLabel = widget.hours > 0
        ? (mInt == 0 ? '${hInt}h' : '${hInt}h ${mInt}min')
        : '—';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: widget.isToday
              ? colors.primary
              : colors.outline.withOpacity(0.3),
          width: widget.isToday ? 1.5 : 0.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Intestazione giorno
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            dayName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          if (widget.isToday) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: colors.primaryContainer,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                'oggi',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: colors.onPrimaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        dateStr,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.onSurface.withOpacity(0.5),
                        ),
                      ),
                    ],
                  ),
                ),
                // Guadagno a destra
                Text(
                  earn,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: widget.hours > 0
                        ? colors.primary
                        : colors.onSurface.withOpacity(0.3),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Selettore ore/minuti (occupa tutta la larghezza)
            TimeInputPicker(
              label: hoursLabel == '—' ? 'Tocca per inserire le ore' : hoursLabel,
              initialValue: widget.hours,
              onChanged: widget.onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── SUMMARY PAGE ─────────────────────────────────────────────────────────────

class SummaryPage extends StatelessWidget {
  final DateTime monday;
  final AppData data;
  final void Function(int) onWeekChange;

  const SummaryPage({
    super.key,
    required this.monday,
    required this.data,
    required this.onWeekChange,
  });

  @override
  Widget build(BuildContext context) {
    // Usa SummaryChartsPage passando tutti i dati storici
    return SummaryChartsPage(entries: data.allEntries);
  }
}

// ─── SETTINGS PAGE ────────────────────────────────────────────────────────────

class SettingsPage extends StatefulWidget {
  final AppData data;
  const SettingsPage({super.key, required this.data});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
      text: widget.data.hourlyRate > 0
          ? widget.data.hourlyRate.toStringAsFixed(2)
          : '',
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _save() async {
    final v = double.tryParse(_ctrl.text.replaceAll(',', '.')) ?? 0;
    await widget.data.saveRate(v);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✓ Paga oraria salvata!'),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return CustomScrollView(
      slivers: [
        SliverAppBar.large(title: const Text('Impostazioni')),
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList.list(
            children: [
              // Rate card
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: colors.outline.withOpacity(0.3),
                    width: 0.5,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Paga oraria',
                          style: TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Text(
                        'Importo ricevuto per ogni ora lavorata',
                        style: TextStyle(
                            fontSize: 13,
                            color: colors.onSurface.withOpacity(0.5)),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text('€',
                              style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w300,
                                  color: colors.onSurface.withOpacity(0.5))),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _ctrl,
                              keyboardType: const TextInputType.numberWithOptions(
                                  decimal: true),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                    RegExp(r'^\d{0,4}([.,]\d{0,2})?')),
                              ],
                              style: const TextStyle(
                                  fontSize: 32, fontWeight: FontWeight.w700),
                              decoration: const InputDecoration(
                                hintText: '0,00',
                                border: UnderlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text('/h',
                              style: TextStyle(
                                  fontSize: 18,
                                  color: colors.onSurface.withOpacity(0.4))),
                        ],
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _save,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Salva paga oraria',
                              style: TextStyle(fontSize: 15)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Info card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Come usare l\'app',
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: colors.onSurface.withOpacity(0.7))),
                    const SizedBox(height: 8),
                    Text(
                      '1. Imposta qui la tua paga oraria.\n'
                      '2. Nella scheda Settimana tocca un giorno per selezionare ore e minuti.\n'
                      '3. Puoi navigare tra le settimane con le frecce.\n'
                      '4. Il Riepilogo mostra grafici e totali per settimana e mese.',
                      style: TextStyle(
                          fontSize: 13,
                          height: 1.7,
                          color: colors.onSurface.withOpacity(0.6)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}