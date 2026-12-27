import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/names.dart';
import '../engine/engine.dart';
import '../notify/home_widget.dart';
import '../notify/reminders.dart';
import '../vrat/calendar.dart';
import '../vrat/observance.dart';

/// Which observances can be followed: each festival on its own, and the
/// monthly vrats by kind.
String followKey(Observance o) => o.kind == ObsKind.festival ? o.id : o.kind.name;

/// Unified Almanac state: language, month system, place, selected date,
/// followed fasts/festivals, reminder times, panchang cache and observances.
class AppModel extends ChangeNotifier {
  AppModel._(
    this._prefs,
    this._hindi,
    this._purnimanta,
    this._place,
    this._follow,
    this._eveningMinutes,
    this._morningMinutes,
    this._remindEvening,
    this._remindMorning,
    this.reminders,
  );

  final SharedPreferences _prefs;
  final Reminders reminders;
  final HomeWidgetSync vratWidget = const HomeWidgetSync();
  bool _hindi;
  bool _purnimanta;
  Place _place;
  final Set<String> _follow;
  int _eveningMinutes, _morningMinutes;
  bool _remindEvening, _remindMorning;

  late DateTime _date = _today();
  List<Observance> _all = const [];
  bool _loading = true;
  int _generation = 0;

  static const defaultKinds = {'ekadashi', 'pradosh', 'purnima', 'amavasya', 'sankashti', 'masikShivratri'};

  static const allFestivalIds = [
    'makar_sankranti',
    'vasant_panchami',
    'maha_shivratri',
    'holika_dahan',
    'holi',
    'chaitra_navratri',
    'ram_navami',
    'hanuman_jayanti',
    'akshaya_tritiya',
    'guru_purnima',
    'raksha_bandhan',
    'janmashtami',
    'ganesh_chaturthi',
    'sharad_navratri',
    'durga_ashtami',
    'dussehra',
    'karwa_chauth',
    'dhanteras',
    'diwali',
    'govardhan_puja',
    'bhai_dooj',
    'chhath',
  ];

  static Future<AppModel> load([SharedPreferences? prefs, Reminders? reminders]) async {
    final p = prefs ?? await SharedPreferences.getInstance();
    Place? place;
    final raw = p.getString('place');
    if (raw != null) {
      try {
        place = Place.fromJson(jsonDecode(raw));
      } on FormatException {
        place = null;
      }
    }
    final saved = p.getStringList('follow');
    return AppModel._(
      p,
      p.getBool('hindi') ?? false,
      p.getBool('purnimanta') ?? false,
      place ?? Place.newDelhi,
      saved?.toSet() ?? {...defaultKinds, ...allFestivalIds},
      p.getInt('eveningMinutes') ?? 20 * 60,
      p.getInt('morningMinutes') ?? 6 * 60 + 30,
      p.getBool('remindEvening') ?? true,
      p.getBool('remindMorning') ?? true,
      reminders ?? Reminders(),
    );
  }

  bool get hindi => _hindi;
  bool get purnimanta => _purnimanta;
  Place get place => _place;
  DateTime get date => _date;
  Set<String> get follow => _follow;
  int get eveningMinutes => _eveningMinutes;
  int get morningMinutes => _morningMinutes;
  bool get remindEvening => _remindEvening;
  bool get remindMorning => _remindMorning;
  bool get loading => _loading;

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime.utc(n.year, n.month, n.day);
  }

  set hindi(bool v) {
    if (v == _hindi) return;
    _hindi = v;
    _prefs.setBool('hindi', v);
    notifyListeners();
    _reschedule();
  }

  set purnimanta(bool v) {
    if (v == _purnimanta) return;
    _purnimanta = v;
    _prefs.setBool('purnimanta', v);
    notifyListeners();
  }

  set place(Place v) {
    _place = v;
    _prefs.setString('place', jsonEncode(v.toJson()));
    notifyListeners();
    refresh();
  }

  set date(DateTime v) {
    final d = DateTime.utc(v.year, v.month, v.day);
    if (d == _date) return;
    _date = d;
    notifyListeners();
  }

  void setFollow(String key, bool on) {
    on ? _follow.add(key) : _follow.remove(key);
    _prefs.setStringList('follow', _follow.toList());
    notifyListeners();
    _reschedule();
  }

  set eveningMinutes(int v) {
    _eveningMinutes = v;
    _prefs.setInt('eveningMinutes', v);
    notifyListeners();
    _reschedule();
  }

  set morningMinutes(int v) {
    _morningMinutes = v;
    _prefs.setInt('morningMinutes', v);
    notifyListeners();
    _reschedule();
  }

  set remindEvening(bool v) {
    _remindEvening = v;
    _prefs.setBool('remindEvening', v);
    notifyListeners();
    _reschedule();
  }

  set remindMorning(bool v) {
    _remindMorning = v;
    _prefs.setBool('remindMorning', v);
    notifyListeners();
    _reschedule();
  }

  void shiftDays(int n) => date = DateTime.utc(_date.year, _date.month, _date.day + n);

  void goToday() => date = _today();

  bool get isToday => _date == _today();

  String t(String en, String hi) => _hindi ? hi : en;

  String bi(Bi b) => b.of(_hindi);

  // ---- panchang cache -----------------------------------------------------

  final _cache = <String, Panchang>{};

  Panchang panchangFor(DateTime d) {
    final key = '${_place.key}|${d.year}-${d.month}-${d.day}';
    if (_cache.length > 90) _cache.clear();
    return _cache.putIfAbsent(key, () => Panchang.compute(_place, d.year, d.month, d.day));
  }

  Panchang get panchang => panchangFor(_date);

  String monthLabel(Panchang p) {
    final idx = _purnimanta ? p.purnimantaMonth : p.amantaMonth;
    final name = bi(Names.month[idx]);
    return p.adhika(purnimanta: _purnimanta) ? '${t('Adhika', 'अधिक')} $name' : name;
  }

  // ---- observances --------------------------------------------------------

  List<Observance> get upcoming {
    final today = _today();
    return [for (final o in visible) if (!o.date.isBefore(today)) o];
  }

  List<Observance> get visible => [for (final o in _all) if (_follow.contains(followKey(o))) o];

  List<Observance> get all => _all;

  List<Observance> on(DateTime date) => [for (final o in visible) if (o.date == date) o];

  Future<void> refresh() async {
    final gen = ++_generation;
    _loading = true;
    notifyListeners();
    final place = _place;
    final year = DateTime.now().year;
    final result = await Isolate.run(
      () => VratCalendar(place).build(DateTime.utc(year, 1, 1), DateTime.utc(year + 1, 12, 31)),
    );
    if (gen != _generation) return;
    _all = result;
    _loading = false;
    notifyListeners();
    await _reschedule();
  }

  Future<void> _reschedule() {
    if (_all.isEmpty) return Future<void>.value();
    vratWidget.update(widgetPayload(items: upcoming, today: _today(), hindi: _hindi));
    return reminders.schedule(
      items: upcoming,
      place: _place,
      hindi: _hindi,
      eveningMinutes: _remindEvening ? _eveningMinutes : null,
      morningMinutes: _remindMorning ? _morningMinutes : null,
    );
  }
}

class AppScope extends InheritedNotifier<AppModel> {
  const AppScope({super.key, required AppModel model, required super.child}) : super(notifier: model);

  static AppModel of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
