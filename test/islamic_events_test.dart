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

import 'package:flutter_test/flutter_test.dart';

import 'package:athan_app/models/islamic_event.dart';
import 'package:athan_app/utils/hijri_date.dart';
import 'package:athan_app/utils/islamic_events.dart';

void main() {
  test('includes the main Islamic occasions', () {
    final List<String> names = islamicEvents
        .map((IslamicEvent event) => event.name)
        .toList();
    expect(names, contains('Eid al-Fitr'));
    expect(names, contains('Eid al-Adha'));
    expect(names, contains('Ramadan begins'));
    expect(names, contains('Day of Ashura'));
    expect(names, contains('Islamic New Year'));
  });

  test('events in a Hijri year are sorted and match their Hijri dates', () {
    final List<IslamicEventOccurrence> events = eventsInHijriYear(1448);
    expect(events, hasLength(islamicEvents.length));

    for (int i = 1; i < events.length; i++) {
      expect(
        events[i].gregorianDate.isBefore(events[i - 1].gregorianDate),
        isFalse,
      );
    }

    final IslamicEventOccurrence eid = events.firstWhere(
      (IslamicEventOccurrence occurrence) =>
          occurrence.event.id == 'eid_al_fitr',
    );
    expect(eid.hijriDate.year, 1448);
    expect(eid.hijriDate.month, 10);
    expect(eid.hijriDate.day, 1);
    expect(
      HijriDate.fromDateTime(eid.gregorianDate).formatted,
      eid.hijriDate.formatted,
    );
  });

  test('events in a Gregorian year all fall within that year', () {
    final List<IslamicEventOccurrence> events = eventsInGregorianYear(2027);
    expect(events, isNotEmpty);

    for (final IslamicEventOccurrence occurrence in events) {
      expect(occurrence.gregorianDate.year, 2027);
    }

    // A Gregorian year overlaps two Hijri years, so events from both appear.
    final Set<int> hijriYears = events
        .map((IslamicEventOccurrence occurrence) => occurrence.hijriDate.year)
        .toSet();
    expect(hijriYears.length, greaterThanOrEqualTo(2));
  });
}
