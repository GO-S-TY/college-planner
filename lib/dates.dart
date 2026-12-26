// Small date/time helpers. Dates are stored as 'YYYY-MM-DD' strings.

const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

String _p(int n) => n.toString().padLeft(2, '0');
String ds(DateTime d) => '${d.year}-${_p(d.month)}-${_p(d.day)}';
DateTime today() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

String todayStr() => ds(DateTime.now());
String addDays(int n) => ds(today().add(Duration(days: n)));
DateTime? parseDs(String s) {
  final p = s.split('-');
  if (p.length != 3) return null;
  final y = int.tryParse(p[0]), m = int.tryParse(p[1]), d = int.tryParse(p[2]);
  if (y == null || m == null || d == null) return null;
  return DateTime(y, m, d);
}

int daysUntil(String s) {
  final d = parseDs(s);
  if (d == null) return 0;
  return (d.difference(today()).inHours / 24).round();
}

String monthName(int m) => _months[m - 1];
String monthShort(int m) => _months[m - 1].substring(0, 3);
String dayName(int weekday) => _days[weekday - 1];
String dayShort(int weekday) => _days[weekday - 1].substring(0, 3);

/// "Mon, Dec 14"
String fmtShort(String s) {
  final d = parseDs(s);
  if (d == null) return '';
  return '${dayShort(d.weekday)}, ${monthShort(d.month)} ${d.day}';
}

/// "Monday, December 14"
String fmtLong(String s) {
  final d = parseDs(s);
  if (d == null) return '';
  return '${dayName(d.weekday)}, ${monthName(d.month)} ${d.day}';
}

/// "Monday, Dec 14"
String fmtMid(String s) {
  final d = parseDs(s);
  if (d == null) return '';
  return '${dayName(d.weekday)}, ${monthShort(d.month)} ${d.day}';
}

String rel(int n) => n == 0
    ? 'Today'
    : n == 1
        ? 'Tomorrow'
        : n == -1
            ? 'Yesterday'
            : n > 0
                ? 'in $n days'
                : '${-n} days ago';

/// "08:30" -> "8:30 AM"
String clockLabel(int h, int m) {
  h = (h + m ~/ 60) % 24;
  m = m % 60;
  final ap = h < 12 ? 'AM' : 'PM';
  final hh = h % 12 == 0 ? 12 : h % 12;
  return '$hh:${_p(m)} $ap';
}

(int, int) parseHm(String t) {
  final p = t.split(':');
  return (int.tryParse(p.isNotEmpty ? p[0] : '') ?? 0, int.tryParse(p.length > 1 ? p[1] : '') ?? 0);
}

String fmtTime(String t) {
  final (h, m) = parseHm(t);
  return clockLabel(h, m);
}

String hms(Duration d) {
  final t = d.inSeconds < 0 ? 0 : (d.inMilliseconds / 1000).ceil();
  final h = t ~/ 3600, m = (t % 3600) ~/ 60, s = t % 60;
  return h > 0 ? '$h:${_p(m)}:${_p(s)}' : '$m:${_p(s)}';
}

String fsize(int b) => b < 1024
    ? '$b B'
    : b < 1048576
        ? '${(b / 1024).toStringAsFixed(1)} KB'
        : '${(b / 1048576).toStringAsFixed(1)} MB';

/// College week: Sunday to Thursday. Friday and Saturday are the weekend.
bool isWeekend(DateTime d) => d.weekday == DateTime.friday || d.weekday == DateTime.saturday;

/// Countdown text that also works for waits longer than a day: "1d 14:05:09".
String countdown(Duration d) {
  final days = d.inSeconds < 0 ? 0 : d.inDays;
  return days > 0 ? '${days}d ${hms(d - Duration(days: days))}' : hms(d);
}

/// Timetable days, Sunday to Thursday.
const schoolDays = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday'];
