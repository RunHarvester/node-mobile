/// Number formatting for volumes and speeds: decimal units like the website ("5 GB"), ported from
/// `crates/rh-node-app/src/view_model/format.rs`.
const _units = ['B', 'kB', 'MB', 'GB', 'TB'];
const bytesPerMegabitPerSec = 125000;
const bytesPerGigabyte = 1000000000;

String formatBytes(int bytes) {
  var value = bytes.toDouble();
  var unit = 0;

  while (value >= 1000 && unit < _units.length - 1) {
    value /= 1000;
    unit++;
  }

  if (unit == 0) return '$bytes ${_units[0]}';

  return '${_trim(value)} ${_units[unit]}';
}

/// Megabits per second as a bare number; the unit is a separate label.
String formatMegabits(int bytesPerSec) => (bytesPerSec * 8 / 1000000).toStringAsFixed(1);

String formatSpeedLimit(int bytesPerSec) => '${bytesPerSec ~/ bytesPerMegabitPerSec} Mbit/s';

/// How long something has lasted: "under a minute", "35 min", "2 h 14 min", "3 d 4 h".
String formatDuration(int secs) {
  final minutes = secs ~/ 60;
  final hours = minutes ~/ 60;
  final days = hours ~/ 24;

  if (days > 0) return '$days d ${hours % 24} h';
  if (hours > 0) return '$hours h ${minutes % 60} min';
  if (minutes > 0) return '$minutes min';

  return 'under a minute';
}

/// How long ago something happened, coarse on purpose: "just now", "5 min ago", "2 h ago".
String formatAgo(int secs) {
  final minutes = secs ~/ 60;

  if (minutes == 0) return 'just now';
  if (minutes < 60) return '$minutes min ago';

  return '${minutes ~/ 60} h ago';
}

String _trim(double value) {
  if (value >= 10) return value.toStringAsFixed(0);

  final text = value.toStringAsFixed(1);

  return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
}
