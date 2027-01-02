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
import 'hijri_date.dart';

/// The Islamic occasions shown on the events screen, in Hijri calendar order.
const List<IslamicEvent> islamicEvents = <IslamicEvent>[
  IslamicEvent(
    id: 'islamic_new_year',
    name: 'Islamic New Year',
    description: 'The first day of Muharram and the start of the Hijri year.',
    hijriMonth: 1,
    hijriDay: 1,
    icon: Icons.flag_outlined,
  ),
  IslamicEvent(
    id: 'ashura',
    name: 'Day of Ashura',
    description: 'The 10th of Muharram, a day of fasting and remembrance. The day that God saved Moses from Pharoh.',
    hijriMonth: 1,
    hijriDay: 10,
    icon: Icons.hiking_outlined,
  ),
  IslamicEvent(
    id: 'ramadan',
    name: 'Ramadan begins',
    description: 'The first day of the month of fasting.',
    hijriMonth: 9,
    hijriDay: 1,
    icon: Icons.nightlight_round,
  ),
  IslamicEvent(
    id: 'last_ten_nights',
    name: 'Last 10 days of Ramadan',
    description:
        'The final ten days and nights of Ramadan, a time of intense '
        'worship and seeking Laylat al-Qadr.',
    hijriMonth: 9,
    hijriDay: 21,
    icon: Icons.star_outline_rounded,
  ),
  IslamicEvent(
    id: 'eid_al_fitr',
    name: 'Eid al-Fitr',
    description: 'The festival marking the end of Ramadan.',
    hijriMonth: 10,
    hijriDay: 1,
    icon: Icons.celebration_outlined,
  ),
  IslamicEvent(
    id: 'arafah',
    name: 'Day of Arafah',
    description: 'The 9th of Dhu al-Hijjah, the day of standing at Arafah.',
    hijriMonth: 12,
    hijriDay: 9,
    icon: Icons.landscape_outlined,
  ),
  IslamicEvent(
    id: 'eid_al_adha',
    name: 'Eid al-Adha',
    description: 'The festival of sacrifice.',
    hijriMonth: 12,
    hijriDay: 10,
    icon: Icons.celebration_rounded,
  ),
];

/// Every event resolved to its Gregorian date in [hijriYear], sorted by date.
List<IslamicEventOccurrence> eventsInHijriYear(int hijriYear) {
  final List<IslamicEventOccurrence> occurrences =
      <IslamicEventOccurrence>[
        for (final IslamicEvent event in islamicEvents)
          _occurrenceFor(event, hijriYear),
      ]..sort(
        (IslamicEventOccurrence a, IslamicEventOccurrence b) =>
            a.gregorianDate.compareTo(b.gregorianDate),
      );
  return occurrences;
}

IslamicEventOccurrence _occurrenceFor(IslamicEvent event, int hijriYear) {
  final HijriDate hijriDate = HijriDate(
    year: hijriYear,
    month: event.hijriMonth,
    day: event.hijriDay,
  );
  return IslamicEventOccurrence(
    event: event,
    hijriDate: hijriDate,
    gregorianDate: hijriDate.toDateTime(),
  );
}

/// Every event whose Gregorian date falls in [gregorianYear], sorted by date.
///
/// A Gregorian year overlaps two (occasionally three) Hijri years, so each
/// overlapping Hijri year is resolved and filtered to the requested year.
List<IslamicEventOccurrence> eventsInGregorianYear(int gregorianYear) {
  final int firstHijriYear = HijriDate.fromDateTime(
    DateTime(gregorianYear, 1, 1),
  ).year;
  final int lastHijriYear = HijriDate.fromDateTime(
    DateTime(gregorianYear, 12, 31),
  ).year;

  final List<IslamicEventOccurrence> occurrences = <IslamicEventOccurrence>[];
  for (
    int hijriYear = firstHijriYear;
    hijriYear <= lastHijriYear;
    hijriYear++
  ) {
    for (final IslamicEventOccurrence occurrence in eventsInHijriYear(
      hijriYear,
    )) {
      if (occurrence.gregorianDate.year == gregorianYear) {
        occurrences.add(occurrence);
      }
    }
  }
  occurrences.sort(
    (IslamicEventOccurrence a, IslamicEventOccurrence b) =>
        a.gregorianDate.compareTo(b.gregorianDate),
  );
  return occurrences;
}
