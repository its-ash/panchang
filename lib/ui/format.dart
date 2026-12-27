import '../app/app_model.dart';
import '../data/names.dart';
import '../engine/engine.dart';
import '../vrat/catalog.dart';
import '../vrat/observance.dart';

/// Formatting of times and dates for the current place and language.
extension Formatting on AppModel {
  String clock(DateTime utc, {DateTime? day}) {
    final l = place.toLocal(utc);
    final h12 = l.hour % 12 == 0 ? 12 : l.hour % 12;
    final mm = l.minute.toString().padLeft(2, '0');
    final suffix = l.hour < 12 ? 'AM' : 'PM';
    final text = '$h12:$mm $suffix';
    if (day != null && (l.day != day.day || l.month != day.month)) {
      return '$text, ${l.day} ${bi(Names.monthNames[l.month - 1]).substring(0, hindi ? null : 3)}';
    }
    return text;
  }

  String clockOfMinutes(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    return '${h % 12 == 0 ? 12 : h % 12}:${m.toString().padLeft(2, '0')} ${h < 12 ? 'AM' : 'PM'}';
  }

  String range(TimeWindow w, {DateTime? day}) => '${clock(w.start, day: day)} - ${clock(w.end, day: day)}';

  String longDate(DateTime d) =>
      '${bi(Names.vaar[d.weekday]!).split(' ').first}, ${d.day} ${bi(Names.monthNames[d.month - 1])} ${d.year}';

  String monthYear(int year, int month) => '${bi(Names.monthNames[month - 1])} $year';

  String tithiName(int index) => bi(Names.tithiOf(index));

  String pakshaName(int tithiIndex) => bi(Names.paksha[tithiIndex < 15 ? 0 : 1]);

  String tithiWithPaksha(int index) {
    final p = index < 15 ? t('Shukla', 'शुक्ल') : t('Krishna', 'कृष्ण');
    return '$p ${tithiName(index)}';
  }

  String until(DateTime utc, {DateTime? day}) =>
      hindi ? '${clock(utc, day: day)} तक' : 'until ${clock(utc, day: day)}';

  String name(Observance o) => nameOf(o).of(hindi);

  String observanceMonthLabel(Observance o) {
    final n = bi(Names.month[o.amantaMonth]);
    return o.adhika ? '${t('Adhika', 'अधिक')} $n' : n;
  }

  String inDays(DateTime date) {
    final n = DateTime.now();
    final d = date.difference(DateTime.utc(n.year, n.month, n.day)).inDays;
    if (d == 0) return t('Today', 'आज');
    if (d == 1) return t('Tomorrow', 'कल');
    if (d == -1) return t('Yesterday', 'बीता कल');
    if (d < 0) return t('${-d} days ago', '${-d} दिन पहले');
    return t('in $d days', '$d दिन बाद');
  }
}
