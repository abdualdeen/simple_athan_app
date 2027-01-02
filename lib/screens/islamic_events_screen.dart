// Simply Athan - prayer times and Qibla app.
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <https://www.gnu.org/licenses/>.

import 'package:material_ui/material_ui.dart';

import '../models/islamic_event.dart';
import '../theme/app_theme.dart';
import '../utils/date_format.dart';
import '../utils/hijri_date.dart';
import '../utils/islamic_events.dart';

/// Which calendar the year selector is browsing.
enum _YearMode { hijri, gregorian }

/// Lists the main Islamic occasions for a chosen Hijri or Gregorian year.
class IslamicEventsScreen extends StatefulWidget {
  const IslamicEventsScreen({super.key, this.today});

  /// Overrides "today" so tests can pin the current date.
  final DateTime? today;

  @override
  State<IslamicEventsScreen> createState() => _IslamicEventsScreenState();
}

class _IslamicEventsScreenState extends State<IslamicEventsScreen> {
  _YearMode _mode = _YearMode.hijri;
  late int _hijriYear;
  late int _gregorianYear;

  DateTime get _today => DateUtils.dateOnly(widget.today ?? DateTime.now());

  @override
  void initState() {
    super.initState();
    final DateTime today = _today;
    _hijriYear = HijriDate.fromDateTime(today).year;
    _gregorianYear = today.year;
  }

  void _changeYear(int delta) {
    setState(() {
      if (_mode == _YearMode.hijri) {
        _hijriYear += delta;
      } else {
        _gregorianYear += delta;
      }
    });
  }

  void _jumpToToday() {
    setState(() {
      final DateTime today = _today;
      _hijriYear = HijriDate.fromDateTime(today).year;
      _gregorianYear = today.year;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final DateTime today = _today;
    final List<IslamicEventOccurrence> occurrences = _mode == _YearMode.hijri
        ? eventsInHijriYear(_hijriYear)
        : eventsInGregorianYear(_gregorianYear);
    final String yearLabel = _mode == _YearMode.hijri
        ? '$_hijriYear AH'
        : '$_gregorianYear CE';

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: palette.primary,
        foregroundColor: palette.onPrimary,
        elevation: 0,
        title: const Text(
          'Islamic Events',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: <Widget>[
          _ModeToggle(mode: _mode, onChanged: _setMode),
          const SizedBox(height: 16),
          _YearSelector(
            label: yearLabel,
            onPrevious: () => _changeYear(-1),
            onNext: () => _changeYear(1),
            onToday: _jumpToToday,
          ),
          const SizedBox(height: 16),
          for (final IslamicEventOccurrence occurrence in occurrences) ...[
            _EventCard(occurrence: occurrence, today: today),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 4),
          const _CalendarNote(),
        ],
      ),
    );
  }

  void _setMode(_YearMode mode) {
    setState(() => _mode = mode);
  }
}

class _ModeToggle extends StatelessWidget {
  const _ModeToggle({required this.mode, required this.onChanged});

  final _YearMode mode;
  final ValueChanged<_YearMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.primary.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: <Widget>[
          _ToggleItem(
            label: 'Hijri year',
            selected: mode == _YearMode.hijri,
            onTap: () => onChanged(_YearMode.hijri),
          ),
          _ToggleItem(
            label: 'Gregorian year',
            selected: mode == _YearMode.gregorian,
            onTap: () => onChanged(_YearMode.gregorian),
          ),
        ],
      ),
    );
  }
}

class _ToggleItem extends StatelessWidget {
  const _ToggleItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return Expanded(
      child: Material(
        color: selected ? palette.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected ? palette.onPrimary : palette.inkMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _YearSelector extends StatelessWidget {
  const _YearSelector({
    required this.label,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
  });

  final String label;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return Row(
      children: <Widget>[
        _YearArrow(
          icon: Icons.chevron_left_rounded,
          tooltip: 'Previous year',
          onTap: onPrevious,
        ),
        Expanded(
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: palette.ink,
              ),
            ),
          ),
        ),
        _YearArrow(
          icon: Icons.chevron_right_rounded,
          tooltip: 'Next year',
          onTap: onNext,
        ),
        const SizedBox(width: 8),
        TextButton(
          onPressed: onToday,
          style: TextButton.styleFrom(
            foregroundColor: palette.primary,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text(
            'Today',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _YearArrow extends StatelessWidget {
  const _YearArrow({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: palette.surface,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, color: palette.primary, size: 22),
          ),
        ),
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.occurrence, required this.today});

  final IslamicEventOccurrence occurrence;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final IslamicEvent event = occurrence.event;
    final int days = _daysUntil(occurrence.gregorianDate, today);
    final bool isToday = days == 0;
    final bool isUpcoming = days > 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isToday
              ? palette.accent
              : palette.primary.withValues(alpha: 0.08),
          width: isToday ? 1.5 : 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: palette.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(event.icon, size: 21, color: palette.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        event.name,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: palette.ink,
                        ),
                      ),
                    ),
                    if (isToday)
                      _Badge(label: 'Today', palette: palette, highlight: true)
                    else if (isUpcoming)
                      _Badge(
                        label: days == 1 ? 'Tomorrow' : 'In $days days',
                        palette: palette,
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  occurrence.hijriDate.formatted,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: palette.label,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  formatGregorianDate(occurrence.gregorianDate),
                  style: TextStyle(fontSize: 12.5, color: palette.inkMuted),
                ),
                const SizedBox(height: 6),
                Text(
                  event.description,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: palette.inkMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.palette,
    this.highlight = false,
  });

  final String label;
  final AppPalette palette;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: (highlight ? palette.accent : palette.primary).withValues(
          alpha: 0.14,
        ),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
          color: highlight ? palette.accentDark : palette.primary,
        ),
      ),
    );
  }
}

class _CalendarNote extends StatelessWidget {
  const _CalendarNote();

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.info_outline_rounded, size: 17, color: palette.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Dates use the tabular Hijri calendar and may differ from local '
              'moon-sighting by a day. Confirm with your local mosque.',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

/// Whole days from [today] to [date]; negative when [date] is in the past.
int _daysUntil(DateTime date, DateTime today) {
  return DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
}
