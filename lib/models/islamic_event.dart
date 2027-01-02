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

import '../utils/hijri_date.dart';

/// A recurring Islamic occasion tied to a fixed Hijri month and day.
@immutable
class IslamicEvent {
  const IslamicEvent({
    required this.id,
    required this.name,
    required this.description,
    required this.hijriMonth,
    required this.hijriDay,
    required this.icon,
  });

  final String id;
  final String name;
  final String description;

  /// 1-based Hijri month (1 = Muharram, 12 = Dhu al-Hijjah).
  final int hijriMonth;

  /// 1-based day of the Hijri month.
  final int hijriDay;

  final IconData icon;
}

/// An [IslamicEvent] resolved to a specific Hijri and Gregorian date.
@immutable
class IslamicEventOccurrence {
  const IslamicEventOccurrence({
    required this.event,
    required this.hijriDate,
    required this.gregorianDate,
  });

  final IslamicEvent event;
  final HijriDate hijriDate;
  final DateTime gregorianDate;
}
