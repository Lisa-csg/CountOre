import 'package:flutter/material.dart';

/// Widget per selezionare ore e minuti con due scroll wheel separati.
/// Restituisce il valore in ore decimali (es. 8h 30m → 8.5)
class TimeInputPicker extends StatefulWidget {
  final double initialValue; // ore decimali
  final ValueChanged<double> onChanged;
  final String label;

  const TimeInputPicker({
    super.key,
    this.initialValue = 0,
    required this.onChanged,
    this.label = 'Ore lavorate',
  });

  @override
  State<TimeInputPicker> createState() => _TimeInputPickerState();
}

class _TimeInputPickerState extends State<TimeInputPicker> {
  late int _hours;
  late int _minutes; // solo multipli di 15: 0, 15, 30, 45

  final List<int> _minuteSteps = [0, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55];

  @override
  void initState() {
    super.initState();
    _hours = widget.initialValue.floor();
    // arrotonda ai 15 minuti più vicini
    int rawMinutes = ((widget.initialValue - _hours) * 60).round();
    _minutes = _minuteSteps.reduce((a, b) =>
        (a - rawMinutes).abs() < (b - rawMinutes).abs() ? a : b);
  }

  void _notify() {
    final value = _hours + _minutes / 60.0;
    widget.onChanged(value);
  }

  void _showPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _PickerSheet(
        initialHours: _hours,
        initialMinutes: _minutes,
        minuteSteps: _minuteSteps,
        onConfirm: (h, m) {
          setState(() {
            _hours = h;
            _minutes = m;
          });
          _notify();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayMinutes = _minutes.toString().padLeft(2, '0');

    return InkWell(
      onTap: () => _showPicker(context),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: theme.colorScheme.outline.withOpacity(0.5)),
          borderRadius: BorderRadius.circular(12),
          color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
        ),
        child: Row(
          children: [
            Icon(Icons.schedule, color: theme.colorScheme.primary, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$_hours h  $displayMinutes min',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.expand_more,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

// ────────────────────────────────────────────────────────────────────────────
// Foglio modale con due CupertinoPicker-style scroll wheel
// ────────────────────────────────────────────────────────────────────────────

class _PickerSheet extends StatefulWidget {
  final int initialHours;
  final int initialMinutes;
  final List<int> minuteSteps;
  final void Function(int hours, int minutes) onConfirm;

  const _PickerSheet({
    required this.initialHours,
    required this.initialMinutes,
    required this.minuteSteps,
    required this.onConfirm,
  });

  @override
  State<_PickerSheet> createState() => _PickerSheetState();
}

class _PickerSheetState extends State<_PickerSheet> {
  late int _hours;
  late int _minutes;
  late FixedExtentScrollController _hourController;
  late FixedExtentScrollController _minuteController;

  @override
  void initState() {
    super.initState();
    _hours = widget.initialHours;
    _minutes = widget.initialMinutes;
    _hourController = FixedExtentScrollController(initialItem: _hours);
    _minuteController = FixedExtentScrollController(
      initialItem: widget.minuteSteps.indexOf(widget.initialMinutes),
    );
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: theme.colorScheme.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          Text(
            'Seleziona durata',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 20),

          // I due wheel
          SizedBox(
            height: 180,
            child: Row(
              children: [
                // ── ORE ──
                Expanded(
                  child: Column(
                    children: [
                      Text('Ore', style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.primary)),
                      const SizedBox(height: 8),
                      Expanded(
                        child: _buildWheel(
                          controller: _hourController,
                          itemCount: 25, // 0–24
                          labelBuilder: (i) => '$i',
                          onSelected: (i) => _hours = i,
                          theme: theme,
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.only(top: 28),
                  child: Text(
                    ':',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w300,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),

                // ── MINUTI ──
                Expanded(
                  child: Column(
                    children: [
                      Text('Minuti', style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.primary)),
                      const SizedBox(height: 8),
                      Expanded(
                        child: _buildWheel(
                          controller: _minuteController,
                          itemCount: widget.minuteSteps.length,
                          labelBuilder: (i) =>
                              widget.minuteSteps[i].toString().padLeft(2, '0'),
                          onSelected: (i) => _minutes = widget.minuteSteps[i],
                          theme: theme,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              widget.onConfirm(_hours, _minutes);
            },
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Conferma'),
          ),
        ],
      ),
    );
  }

  Widget _buildWheel({
    required FixedExtentScrollController controller,
    required int itemCount,
    required String Function(int) labelBuilder,
    required void Function(int) onSelected,
    required ThemeData theme,
  }) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Highlight riga selezionata
        Container(
          height: 44,
          decoration: BoxDecoration(
            color: theme.colorScheme.primaryContainer.withOpacity(0.4),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        ListWheelScrollView.useDelegate(
          controller: controller,
          itemExtent: 44,
          diameterRatio: 1.6,
          perspective: 0.003,
          physics: const FixedExtentScrollPhysics(),
          onSelectedItemChanged: onSelected,
          childDelegate: ListWheelChildBuilderDelegate(
            builder: (context, index) {
              if (index < 0 || index >= itemCount) return null;
              return Center(
                child: Text(
                  labelBuilder(index),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              );
            },
            childCount: itemCount,
          ),
        ),
      ],
    );
  }
}