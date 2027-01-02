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
import 'package:material_ui/material_ui.dart';

import 'package:athan_app/screens/islamic_events_screen.dart';
import 'package:athan_app/theme/app_theme.dart';

Widget _wrap(Widget child) {
  return MaterialApp(theme: AppTheme.light, home: child);
}

void main() {
  testWidgets('shows the current Hijri year and its events', (
    WidgetTester tester,
  ) async {
    // 1 Ramadan 1448 AH falls on 8 February 2027 in the tabular calendar.
    await tester.pumpWidget(
      _wrap(IslamicEventsScreen(today: DateTime(2027, 2, 8))),
    );

    expect(find.text('Islamic Events'), findsOneWidget);
    expect(find.text('1448 AH'), findsOneWidget);
    expect(find.text('Islamic New Year'), findsOneWidget);
    expect(find.text('Day of Ashura'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Ramadan begins'),
      300,
      scrollable: find.byType(Scrollable),
    );
    expect(find.text('Ramadan begins'), findsOneWidget);
    expect(find.text('Today'), findsWidgets);

    await tester.scrollUntilVisible(
      find.text('Eid al-Fitr'),
      300,
      scrollable: find.byType(Scrollable),
    );
    expect(find.text('Eid al-Fitr'), findsOneWidget);
  });

  testWidgets('switches to the Gregorian year view', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      _wrap(IslamicEventsScreen(today: DateTime(2027, 2, 8))),
    );

    await tester.tap(find.text('Gregorian year'));
    await tester.pumpAndSettle();

    expect(find.text('2027 CE'), findsOneWidget);
    expect(find.text('Ramadan begins'), findsOneWidget);
  });

  testWidgets('navigates to the next year', (WidgetTester tester) async {
    await tester.pumpWidget(
      _wrap(IslamicEventsScreen(today: DateTime(2027, 2, 8))),
    );

    await tester.tap(find.byTooltip('Next year'));
    await tester.pumpAndSettle();

    expect(find.text('1449 AH'), findsOneWidget);
  });
}
