import 'dart:math' as math;
import 'package:flutter/material.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// MODELLI DATI (adatta a quelli che già hai nel progetto)
/// ─────────────────────────────────────────────────────────────────────────────

class DayEntry {
  final DateTime date;
  final double hours; // ore decimali
  final double hourlyRate;

  const DayEntry({
    required this.date,
    required this.hours,
    required this.hourlyRate,
  });

  double get earnings => hours * hourlyRate;
}

/// ─────────────────────────────────────────────────────────────────────────────
/// PAGINA RIEPILOGO CON GRAFICI
/// ─────────────────────────────────────────────────────────────────────────────

class SummaryChartsPage extends StatefulWidget {
  final List<DayEntry> entries;

  const SummaryChartsPage({super.key, required this.entries});

  @override
  State<SummaryChartsPage> createState() => _SummaryChartsPageState();
}

class _SummaryChartsPageState extends State<SummaryChartsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  // 0 = Settimana corrente, 1 = Andamento mensile
  int _view = 0;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    _tab.addListener(() => setState(() => _view = _tab.index));
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  // ── dati aggregati ──────────────────────────────────────────────────────────

  /// Raggruppa per giorno della settimana corrente (lun–dom)
  List<_BarData> get _weeklyBars {
    final now = DateTime.now();
    // lunedì di questa settimana
    final monday = now.subtract(Duration(days: now.weekday - 1));

    return List.generate(7, (i) {
      final day = monday.add(Duration(days: i));
      final entries = widget.entries.where((e) =>
          e.date.year == day.year &&
          e.date.month == day.month &&
          e.date.day == day.day);
      final hours = entries.fold(0.0, (s, e) => s + e.hours);
      final earnings = entries.fold(0.0, (s, e) => s + e.earnings);
      return _BarData(
        label: _shortWeekday(day.weekday),
        hours: hours,
        earnings: earnings,
        isToday: day.day == now.day &&
            day.month == now.month &&
            day.year == now.year,
      );
    });
  }

  /// Aggrega per settimana degli ultimi 8 mesi
  List<_BarData> get _monthlyBars {
    if (widget.entries.isEmpty) return [];
    final now = DateTime.now();
    // Raggruppa per mese (ultimi 6 mesi)
    final result = <_BarData>[];
    for (int m = 5; m >= 0; m--) {
      final target = DateTime(now.year, now.month - m, 1);
      final entries = widget.entries.where((e) =>
          e.date.year == target.year && e.date.month == target.month);
      final hours = entries.fold(0.0, (s, e) => s + e.hours);
      final earnings = entries.fold(0.0, (s, e) => s + e.earnings);
      result.add(_BarData(
        label: _shortMonth(target.month),
        hours: hours,
        earnings: earnings,
        isToday: target.month == now.month && target.year == now.year,
      ));
    }
    return result;
  }

  double get _totalHoursWeek =>
      _weeklyBars.fold(0.0, (s, b) => s + b.hours);
  double get _totalEarningsWeek =>
      _weeklyBars.fold(0.0, (s, b) => s + b.earnings);

  // ── build ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riepilogo'),
        bottom: TabBar(
          controller: _tab,
          tabs: const [
            Tab(text: 'Settimana'),
            Tab(text: 'Mensile'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          _WeeklyView(
            bars: _weeklyBars,
            totalHours: _totalHoursWeek,
            totalEarnings: _totalEarningsWeek,
            theme: theme,
          ),
          _MonthlyView(
            bars: _monthlyBars,
            theme: theme,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// VIEW SETTIMANALE
// ─────────────────────────────────────────────────────────────────────────────

class _WeeklyView extends StatefulWidget {
  final List<_BarData> bars;
  final double totalHours;
  final double totalEarnings;
  final ThemeData theme;

  const _WeeklyView({
    required this.bars,
    required this.totalHours,
    required this.totalEarnings,
    required this.theme,
  });

  @override
  State<_WeeklyView> createState() => _WeeklyViewState();
}

class _WeeklyViewState extends State<_WeeklyView> {
  bool _showEarnings = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Schede riepilogo ──────────────────────────────────────────────
          Row(
            children: [
              _StatCard(
                label: 'Ore totali',
                value: _fmtHours(widget.totalHours),
                icon: Icons.schedule,
                color: t.colorScheme.primary,
                theme: t,
              ),
              const SizedBox(width: 12),
              _StatCard(
                label: 'Guadagno',
                value: _fmtEuro(widget.totalEarnings),
                icon: Icons.euro,
                color: t.colorScheme.tertiary,
                theme: t,
              ),
            ],
          ),
          const SizedBox(height: 28),

          // ── Toggle ore / guadagni ─────────────────────────────────────────
          Row(
            children: [
              Text(
                'Barre settimanali',
                style: t.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              _ToggleChip(
                label: 'Ore',
                selected: !_showEarnings,
                onTap: () => setState(() => _showEarnings = false),
                theme: t,
              ),
              const SizedBox(width: 8),
              _ToggleChip(
                label: '€',
                selected: _showEarnings,
                onTap: () => setState(() => _showEarnings = true),
                theme: t,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Grafico a barre settimanale ───────────────────────────────────
          _BarChart(
            bars: widget.bars,
            showEarnings: _showEarnings,
            theme: t,
          ),

          const SizedBox(height: 32),

          // ── Tabella giorni ────────────────────────────────────────────────
          Text(
            'Dettaglio giorni',
            style: t.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          ...widget.bars.map((b) => _DayRow(bar: b, theme: t)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// VIEW MENSILE – linea andamento
// ─────────────────────────────────────────────────────────────────────────────

class _MonthlyView extends StatefulWidget {
  final List<_BarData> bars;
  final ThemeData theme;

  const _MonthlyView({required this.bars, required this.theme});

  @override
  State<_MonthlyView> createState() => _MonthlyViewState();
}

class _MonthlyViewState extends State<_MonthlyView> {
  bool _showEarnings = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;
    final totalHours =
        widget.bars.fold(0.0, (s, b) => s + b.hours);
    final totalEarnings =
        widget.bars.fold(0.0, (s, b) => s + b.earnings);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _StatCard(
                label: 'Ore (6 mesi)',
                value: _fmtHours(totalHours),
                icon: Icons.bar_chart,
                color: t.colorScheme.primary,
                theme: t,
              ),
              const SizedBox(width: 12),
              _StatCard(
                label: 'Guadagno (6 mesi)',
                value: _fmtEuro(totalEarnings),
                icon: Icons.trending_up,
                color: t.colorScheme.tertiary,
                theme: t,
              ),
            ],
          ),
          const SizedBox(height: 28),

          Row(
            children: [
              Text(
                'Andamento mensile',
                style: t.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              _ToggleChip(
                label: 'Ore',
                selected: !_showEarnings,
                onTap: () => setState(() => _showEarnings = false),
                theme: t,
              ),
              const SizedBox(width: 8),
              _ToggleChip(
                label: '€',
                selected: _showEarnings,
                onTap: () => setState(() => _showEarnings = true),
                theme: t,
              ),
            ],
          ),
          const SizedBox(height: 16),

          _LineChart(
            bars: widget.bars,
            showEarnings: _showEarnings,
            theme: t,
          ),

          const SizedBox(height: 28),
          Text(
            'Per mese',
            style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          ...widget.bars.map((b) => _DayRow(bar: b, theme: t)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// GRAFICO A BARRE (custom painter)
// ─────────────────────────────────────────────────────────────────────────────

class _BarChart extends StatefulWidget {
  final List<_BarData> bars;
  final bool showEarnings;
  final ThemeData theme;

  const _BarChart({
    required this.bars,
    required this.showEarnings,
    required this.theme,
  });

  @override
  State<_BarChart> createState() => _BarChartState();
}

class _BarChartState extends State<_BarChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _anim;
  late Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _anim =
        AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _progress =
        CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic);
    _anim.forward();
  }

  @override
  void didUpdateWidget(_BarChart old) {
    super.didUpdateWidget(old);
    if (old.showEarnings != widget.showEarnings) {
      _anim.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final values = widget.showEarnings
        ? widget.bars.map((b) => b.earnings).toList()
        : widget.bars.map((b) => b.hours).toList();
    final max = values.fold(0.0, math.max);

    return AnimatedBuilder(
      animation: _progress,
      builder: (_, __) => CustomPaint(
        size: const Size(double.infinity, 200),
        painter: _BarPainter(
          bars: widget.bars,
          values: values,
          maxValue: max == 0 ? 1 : max,
          progress: _progress.value,
          primaryColor: widget.theme.colorScheme.primary,
          todayColor: widget.theme.colorScheme.tertiary,
          labelColor: widget.theme.colorScheme.onSurfaceVariant,
          showEarnings: widget.showEarnings,
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  final List<_BarData> bars;
  final List<double> values;
  final double maxValue;
  final double progress;
  final Color primaryColor;
  final Color todayColor;
  final Color labelColor;
  final bool showEarnings;

  _BarPainter({
    required this.bars,
    required this.values,
    required this.maxValue,
    required this.progress,
    required this.primaryColor,
    required this.todayColor,
    required this.labelColor,
    required this.showEarnings,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const labelH = 36.0;
    const topPad = 24.0;
    final chartH = size.height - labelH - topPad;
    final barW = size.width / bars.length;
    final innerW = barW * 0.55;

    final paint = Paint()..style = PaintingStyle.fill;
    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    for (int i = 0; i < bars.length; i++) {
      final bar = bars[i];
      final value = values[i];
      final ratio = (value / maxValue) * progress;
      final barH = chartH * ratio;
      final left = i * barW + (barW - innerW) / 2;
      final top = topPad + chartH - barH;

      paint.color = bar.isToday ? todayColor : primaryColor.withOpacity(0.75);

      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(left, top, innerW, barH),
        topLeft: const Radius.circular(6),
        topRight: const Radius.circular(6),
      );
      canvas.drawRRect(rect, paint);

      // valore sopra la barra
      if (value > 0 && progress > 0.5) {
        final label = showEarnings ? '€${value.toStringAsFixed(0)}' : '${value.toStringAsFixed(1)}h';
        textPainter.text = TextSpan(
          text: label,
          style: TextStyle(
            fontSize: 10,
            color: bar.isToday ? todayColor : primaryColor,
            fontWeight: FontWeight.w600,
          ),
        );
        textPainter.layout();
        textPainter.paint(
          canvas,
          Offset(left + innerW / 2 - textPainter.width / 2, top - 18),
        );
      }

      // etichetta giorno
      textPainter.text = TextSpan(
        text: bar.label,
        style: TextStyle(
          fontSize: 12,
          color: bar.isToday ? todayColor : labelColor,
          fontWeight: bar.isToday ? FontWeight.w700 : FontWeight.w400,
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(
          left + innerW / 2 - textPainter.width / 2,
          size.height - labelH + 8,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.progress != progress ||
      old.showEarnings != showEarnings ||
      old.maxValue != maxValue;
}

// ─────────────────────────────────────────────────────────────────────────────
// GRAFICO A LINEA (andamento mensile)
// ─────────────────────────────────────────────────────────────────────────────

class _LineChart extends StatefulWidget {
  final List<_BarData> bars;
  final bool showEarnings;
  final ThemeData theme;

  const _LineChart({
    required this.bars,
    required this.showEarnings,
    required this.theme,
  });

  @override
  State<_LineChart> createState() => _LineChartState();
}

class _LineChartState extends State<_LineChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _anim;
  late Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _progress = CurvedAnimation(parent: _anim, curve: Curves.easeInOut);
    _anim.forward();
  }

  @override
  void didUpdateWidget(_LineChart old) {
    super.didUpdateWidget(old);
    if (old.showEarnings != widget.showEarnings) _anim.forward(from: 0);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final values = widget.showEarnings
        ? widget.bars.map((b) => b.earnings).toList()
        : widget.bars.map((b) => b.hours).toList();
    final max = values.fold(0.0, math.max);

    return AnimatedBuilder(
      animation: _progress,
      builder: (_, __) => CustomPaint(
        size: const Size(double.infinity, 200),
        painter: _LinePainter(
          bars: widget.bars,
          values: values,
          maxValue: max == 0 ? 1 : max,
          progress: _progress.value,
          primaryColor: widget.theme.colorScheme.primary,
          todayColor: widget.theme.colorScheme.tertiary,
          labelColor: widget.theme.colorScheme.onSurfaceVariant,
          showEarnings: widget.showEarnings,
        ),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  final List<_BarData> bars;
  final List<double> values;
  final double maxValue;
  final double progress;
  final Color primaryColor;
  final Color todayColor;
  final Color labelColor;
  final bool showEarnings;

  _LinePainter({
    required this.bars,
    required this.values,
    required this.maxValue,
    required this.progress,
    required this.primaryColor,
    required this.todayColor,
    required this.labelColor,
    required this.showEarnings,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (bars.isEmpty) return;

    const labelH = 36.0;
    const topPad = 24.0;
    final chartH = size.height - labelH - topPad;
    final n = bars.length;
    final stepX = size.width / (n - 1).clamp(1, 999);

    Offset point(int i) {
      final ratio = values[i] / maxValue;
      return Offset(
        i * stepX,
        topPad + chartH * (1 - ratio),
      );
    }

    // area riempimento
    if (n >= 2) {
      final path = Path()..moveTo(0, size.height - labelH);
      for (int i = 0; i < n; i++) {
        final p = point(i);
        if (i == 0) {
          path.lineTo(p.dx, p.dy);
        } else {
          final prev = point(i - 1);
          final cx = (prev.dx + p.dx) / 2;
          path.cubicTo(cx, prev.dy, cx, p.dy, p.dx, p.dy);
        }
      }
      path.lineTo((n - 1) * stepX, size.height - labelH);
      path.close();

      canvas.drawPath(
        path,
        Paint()
          ..color = primaryColor.withOpacity(0.08)
          ..style = PaintingStyle.fill,
      );

      // linea
      final linePath = Path();
      for (int i = 0; i < n; i++) {
        final p = point(i);
        if (i == 0) {
          linePath.moveTo(p.dx, p.dy);
        } else {
          final prev = point(i - 1);
          final cx = (prev.dx + p.dx) / 2;
          linePath.cubicTo(cx, prev.dy, cx, p.dy, p.dx, p.dy);
        }
      }

      // clip progresso
      canvas.save();
      canvas.clipRect(
          Rect.fromLTWH(0, 0, size.width * progress, size.height));
      canvas.drawPath(
        linePath,
        Paint()
          ..color = primaryColor
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
      canvas.restore();
    }

    // punti + etichette
    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    for (int i = 0; i < n; i++) {
      if (i / (n - 1) > progress) continue;
      final p = point(i);
      final isToday = bars[i].isToday;
      canvas.drawCircle(
        p,
        isToday ? 6 : 4,
        Paint()..color = isToday ? todayColor : primaryColor,
      );
      canvas.drawCircle(
        p,
        isToday ? 3 : 2,
        Paint()..color = Colors.white,
      );

      // label mese
      textPainter.text = TextSpan(
        text: bars[i].label,
        style: TextStyle(
          fontSize: 11,
          color: isToday ? todayColor : labelColor,
          fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(p.dx - textPainter.width / 2, size.height - labelH + 8),
      );

      // valore sopra
      if (values[i] > 0) {
        final lbl = showEarnings
            ? '€${values[i].toStringAsFixed(0)}'
            : '${values[i].toStringAsFixed(1)}h';
        textPainter.text = TextSpan(
          text: lbl,
          style: TextStyle(
              fontSize: 10,
              color: isToday ? todayColor : primaryColor,
              fontWeight: FontWeight.w600),
        );
        textPainter.layout();
        textPainter.paint(
          canvas,
          Offset(p.dx - textPainter.width / 2, p.dy - 18),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.progress != progress || old.showEarnings != showEarnings;
}

// ─────────────────────────────────────────────────────────────────────────────
// WIDGET PICCOLI
// ─────────────────────────────────────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final ThemeData theme;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.15)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: theme.textTheme.labelSmall
                          ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 2),
                  Text(value,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700, color: color)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  final _BarData bar;
  final ThemeData theme;

  const _DayRow({required this.bar, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Text(
              bar.label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight:
                    bar.isToday ? FontWeight.w700 : FontWeight.w400,
                color: bar.isToday
                    ? theme.colorScheme.tertiary
                    : theme.colorScheme.onSurface,
              ),
            ),
          ),
          Expanded(
            child: LinearProgressIndicator(
              value: bar.hours > 0 ? (bar.hours / 12).clamp(0, 1) : 0,
              backgroundColor:
                  theme.colorScheme.surfaceVariant.withOpacity(0.5),
              color: bar.isToday
                  ? theme.colorScheme.tertiary
                  : theme.colorScheme.primary,
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 52,
            child: Text(
              _fmtHours(bar.hours),
              textAlign: TextAlign.right,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          SizedBox(
            width: 64,
            child: Text(
              _fmtEuro(bar.earnings),
              textAlign: TextAlign.right,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final ThemeData theme;

  const _ToggleChip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? theme.colorScheme.primary
              : theme.colorScheme.surfaceVariant.withOpacity(0.5),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: selected
                ? theme.colorScheme.onPrimary
                : theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DATI INTERNI
// ─────────────────────────────────────────────────────────────────────────────

class _BarData {
  final String label;
  final double hours;
  final double earnings;
  final bool isToday;

  const _BarData({
    required this.label,
    required this.hours,
    required this.earnings,
    this.isToday = false,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// UTILITY
// ─────────────────────────────────────────────────────────────────────────────

String _fmtHours(double h) {
  final hrs = h.floor();
  final mins = ((h - hrs) * 60).round();
  if (hrs == 0 && mins == 0) return '0h';
  if (mins == 0) return '${hrs}h';
  return '${hrs}h ${mins}m';
}

String _fmtEuro(double e) {
  return '€${e.toStringAsFixed(2)}';
}

String _shortWeekday(int wd) {
  const days = ['Lun', 'Mar', 'Mer', 'Gio', 'Ven', 'Sab', 'Dom'];
  return days[(wd - 1).clamp(0, 6)];
}

String _shortMonth(int m) {
  const months = [
    'Gen', 'Feb', 'Mar', 'Apr', 'Mag', 'Giu',
    'Lug', 'Ago', 'Set', 'Ott', 'Nov', 'Dic'
  ];
  return months[(m - 1).clamp(0, 11)];
}
