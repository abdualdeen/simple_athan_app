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

import '../controllers/prayer_times_controller.dart';
import '../models/app_location.dart';
import '../models/prayer.dart';
import '../models/prayer_schedule.dart';
import '../models/prayer_settings.dart';
import '../theme/app_theme.dart';
import '../utils/date_format.dart';
import '../utils/location_name.dart';

/// A month-at-a-glance table of every prayer time for the shown location.
class MonthlyPrayerTimesScreen extends StatefulWidget {
  const MonthlyPrayerTimesScreen({super.key, required this.controller});

  final PrayerTimesController controller;

  @override
  State<MonthlyPrayerTimesScreen> createState() =>
      _MonthlyPrayerTimesScreenState();
}

class _MonthlyPrayerTimesScreenState extends State<MonthlyPrayerTimesScreen> {
  late DateTime _month;
  List<PrayerSchedule> _schedules = const <PrayerSchedule>[];
  AppLocation? _cachedLocation;
  PrayerSettings? _cachedSettings;

  @override
  void initState() {
    super.initState();
    final DateTime now = widget.controller.now;
    _month = DateTime(now.year, now.month);
    widget.controller.addListener(_handleControllerChanged);
    _rebuildSchedules();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerChanged);
    super.dispose();
  }

  /// The controller ticks every second; only rebuild when the location or
  /// calculation settings actually change, not on every tick.
  void _handleControllerChanged() {
    if (widget.controller.location != _cachedLocation ||
        widget.controller.settings != _cachedSettings) {
      setState(_rebuildSchedules);
    }
  }

  void _rebuildSchedules() {
    final AppLocation location = widget.controller.location;
    final PrayerSettings settings = widget.controller.settings;
    _cachedLocation = location;
    _cachedSettings = settings;
    final int daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    _schedules = <PrayerSchedule>[
      for (int day = 1; day <= daysInMonth; day++)
        widget.controller.scheduleForDate(
          DateTime(_month.year, _month.month, day),
        ),
    ];
  }

  void _changeMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      _rebuildSchedules();
    });
  }

  void _goToCurrentMonth() {
    final DateTime now = widget.controller.now;
    setState(() {
      _month = DateTime(now.year, now.month);
      _rebuildSchedules();
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final DateTime today = DateUtils.dateOnly(widget.controller.now);
    final bool isCurrentMonth =
        today.year == _month.year && today.month == _month.month;

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: palette.primary,
        foregroundColor: palette.onPrimary,
        elevation: 0,
        title: const Text(
          'Monthly Prayer Times',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              children: <Widget>[
                _MonthSelector(
                  label: formatMonthYear(_month),
                  onPrevious: () => _changeMonth(-1),
                  onNext: () => _changeMonth(1),
                  onThisMonth: _goToCurrentMonth,
                ),
                const SizedBox(height: 4),
                Text(
                  '${abbreviateLocationName(widget.controller.location.name)} • '
                  '${widget.controller.settings.method.label}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: palette.inkMuted),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: palette.primary.withValues(alpha: 0.08),
                  ),
                ),
                child: Column(
                  children: <Widget>[
                    const _TableHeader(),
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: palette.primary.withValues(alpha: 0.1),
                    ),
                    Expanded(
                      child: ListView.separated(
                        padding: EdgeInsets.zero,
                        itemCount: _schedules.length,
                        separatorBuilder: (BuildContext context, int index) =>
                            Divider(
                              height: 1,
                              thickness: 1,
                              color: palette.primary.withValues(alpha: 0.07),
                            ),
                        itemBuilder: (BuildContext context, int index) {
                          final PrayerSchedule schedule = _schedules[index];
                          final bool isToday =
                              isCurrentMonth && schedule.date.day == today.day;
                          return _DayRow(
                            schedule: schedule,
                            isToday: isToday,
                            striped: index.isOdd,
                          );
                        },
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
  }
}

class _MonthSelector extends StatelessWidget {
  const _MonthSelector({
    required this.label,
    required this.onPrevious,
    required this.onNext,
    required this.onThisMonth,
  });

  final String label;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onThisMonth;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    return Row(
      children: <Widget>[
        _MonthArrow(
          icon: Icons.chevron_left_rounded,
          tooltip: 'Previous month',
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
        _MonthArrow(
          icon: Icons.chevron_right_rounded,
          tooltip: 'Next month',
          onTap: onNext,
        ),
        const SizedBox(width: 8),
        TextButton(
          onPressed: onThisMonth,
          style: TextButton.styleFrom(
            foregroundColor: palette.primary,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text(
            'This month',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _MonthArrow extends StatelessWidget {
  const _MonthArrow({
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

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final Color dividerColor = palette.primary.withValues(alpha: 0.1);
    return Container(
      color: palette.primary.withValues(alpha: 0.06),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: _dateColumnWidth,
            child: Text(
              'Date',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: palette.label,
              ),
            ),
          ),
          _ColumnDivider(color: dividerColor, height: 14),
          for (int i = 0; i < _prayerColumns.length; i++) ...<Widget>[
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _prayerColumns[i].label,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: palette.label,
                    ),
                  ),
                ),
              ),
            ),
            if (i < _prayerColumns.length - 1)
              _ColumnDivider(color: dividerColor, height: 14),
          ],
        ],
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.schedule,
    required this.isToday,
    required this.striped,
  });

  final PrayerSchedule schedule;
  final bool isToday;
  final bool striped;

  @override
  Widget build(BuildContext context) {
    final AppPalette palette = context.palette;
    final Color baseColor = isToday ? palette.onPrimary : palette.ink;
    final Color mutedColor = isToday
        ? palette.onPrimary.withValues(alpha: 0.7)
        : palette.inkMuted;
    final Color dividerColor = isToday
        ? palette.onPrimary.withValues(alpha: 0.2)
        : palette.primary.withValues(alpha: 0.08);
    final Color background = isToday
        ? palette.primary
        : (striped
              ? palette.primary.withValues(alpha: 0.03)
              : Colors.transparent);
    final Map<PrayerId, PrayerTime> byId = <PrayerId, PrayerTime>{
      for (final PrayerTime prayer in schedule.prayers) prayer.id: prayer,
    };

    return Container(
      color: background,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: _dateColumnWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${schedule.date.day}',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: baseColor,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
                Text(
                  formatShortWeekday(schedule.date),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: mutedColor,
                  ),
                ),
              ],
            ),
          ),
          _ColumnDivider(color: dividerColor, height: 24),
          for (int i = 0; i < _prayerColumns.length; i++) ...<Widget>[
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    formatClockTime(byId[_prayerColumns[i]]!.time),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: baseColor,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (i < _prayerColumns.length - 1)
              _ColumnDivider(color: dividerColor, height: 24),
          ],
        ],
      ),
    );
  }
}

class _ColumnDivider extends StatelessWidget {
  const _ColumnDivider({required this.color, required this.height});

  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: height, color: color);
  }
}

/// The prayer columns shown in the table; sunrise is omitted.
const List<PrayerId> _prayerColumns = <PrayerId>[
  PrayerId.fajr,
  PrayerId.dhuhr,
  PrayerId.asr,
  PrayerId.maghrib,
  PrayerId.isha,
];

const double _dateColumnWidth = 40;
