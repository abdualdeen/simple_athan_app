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

/// Conversion between the Gregorian and the tabular (arithmetic) Hijri
/// calendar.
///
/// The tabular calendar is a good approximation for display purposes, but it
/// can differ from the locally observed (moon-sighting) date by a day. Once the
/// app gains a location-aware calculation engine this should be replaced with
/// an Umm al-Qura or moon-sighting based conversion.
class HijriDate {
  const HijriDate({required this.year, required this.month, required this.day});

  final int year;
  final int month;
  final int day;

  static const List<String> monthNames = <String>[
    'Muharram',
    'Safar',
    "Rabi' al-Awwal",
    "Rabi' al-Thani",
    'Jumada al-Awwal',
    'Jumada al-Thani',
    'Rajab',
    "Sha'ban",
    'Ramadan',
    'Shawwal',
    "Dhu al-Qi'dah",
    'Dhu al-Hijjah',
  ];

  static const List<String> monthNamesArabic = <String>[
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الثاني',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  factory HijriDate.fromDateTime(DateTime date) {
    final int julianDay = _gregorianToJulianDay(
      date.year,
      date.month,
      date.day,
    );
    return _fromJulianDay(julianDay);
  }

  /// The Gregorian date (at local midnight) this Hijri date falls on.
  DateTime toDateTime() {
    final int julianDay = _hijriToJulianDay(year, month, day);
    return _gregorianFromJulianDay(julianDay);
  }

  String get monthName => monthNames[month - 1];

  String get monthNameArabic => monthNamesArabic[month - 1];

  /// e.g. `21 Jumada al-Awwal 1448 AH`.
  String get formatted => '$day $monthName $year AH';

  static int _gregorianToJulianDay(int year, int month, int day) {
    final int a = ((14 - month) / 12).floor();
    final int y = year + 4800 - a;
    final int m = month + 12 * a - 3;
    return day +
        ((153 * m + 2) / 5).floor() +
        365 * y +
        (y / 4).floor() -
        (y / 100).floor() +
        (y / 400).floor() -
        32045;
  }

  static int _hijriToJulianDay(int year, int month, int day) {
    return ((11 * year + 3) / 30).floor() +
        354 * year +
        30 * month -
        ((month - 1) / 2).floor() +
        day +
        1948440 -
        385;
  }

  static DateTime _gregorianFromJulianDay(int julianDay) {
    final int a = julianDay + 32044;
    final int b = ((4 * a + 3) / 146097).floor();
    final int c = a - ((146097 * b) / 4).floor();
    final int d = ((4 * c + 3) / 1461).floor();
    final int e = c - ((1461 * d) / 4).floor();
    final int m = ((5 * e + 2) / 153).floor();
    final int day = e - ((153 * m + 2) / 5).floor() + 1;
    final int month = m + 3 - 12 * (m / 10).floor();
    final int year = 100 * b + d - 4800 + (m / 10).floor();
    return DateTime(year, month, day);
  }

  static HijriDate _fromJulianDay(int julianDay) {
    int l = julianDay - 1948440 + 10632;
    final int n = ((l - 1) / 10631).floor();
    l = l - 10631 * n + 354;
    final int j =
        (((10985 - l) / 5316).floor()) * (((50 * l) / 17719).floor()) +
        ((l / 5670).floor()) * (((43 * l) / 15238).floor());
    l =
        l -
        (((30 - j) / 15).floor()) * (((17719 * j) / 50).floor()) -
        ((j / 16).floor()) * (((15238 * j) / 43).floor()) +
        29;
    final int month = ((24 * l) / 709).floor();
    final int day = l - ((709 * month) / 24).floor();
    final int year = 30 * n + j - 30;
    return HijriDate(year: year, month: month, day: day);
  }
}
