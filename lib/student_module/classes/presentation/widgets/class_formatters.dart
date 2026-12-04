import 'package:flutter/material.dart';
import 'package:game_edu/common/theme/app_palette.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

DateTime toIst(DateTime dt) => dt.toUtc().add(const Duration(hours: 5, minutes: 30));

String formatDate(DateTime dt) {
  final d = toIst(dt);
  return '${d.day} ${_months[d.month - 1]} ${d.year}';
}

String formatTime(DateTime dt) {
  final d = toIst(dt);
  final h = d.hour % 12;
  return '${h == 0 ? 12 : h}:${_two(d.minute)} ${d.hour < 12 ? "AM" : "PM"}';
}

String formatRange(DateTime start, DateTime end) =>
    '${formatTime(start)} - ${formatTime(end)}';

String formatDuration(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes % 60;
  if (h == 0) return '${m}m';
  return m == 0 ? '${h}h' : '${h}h ${m}m';
}

String _two(int n) => n.toString().padLeft(2, '0');

String formatCountdown(Duration remaining) {
  final seconds = remaining.isNegative ? 0 : (remaining.inMicroseconds + 999999) ~/ 1000000;
  return '${_two(seconds ~/ 3600)}:${_two(seconds ~/ 60 % 60)}:${_two(seconds % 60)}';
}

class ClassThumb {
  const ClassThumb(this.icon, this.colors);
  final IconData icon;
  final List<Color> colors;
}

class ClassThumbnails {
  ClassThumbnails._();
  static const _icons = {
    'track_design': Icons.route_outlined, 'game_design': Icons.sports_esports_outlined,
    'unity': Icons.view_in_ar_outlined, 'unreal_engine': Icons.videocam_outlined,
    'esports': Icons.emoji_events_outlined, 'level_design': Icons.location_on_outlined,
    'game_audio': Icons.music_note_outlined, 'pixel_art': Icons.image_outlined,
    'modeling_3d': Icons.view_in_ar_outlined, 'csharp': Icons.code_rounded,
  };
  static const _gradients = [
    [AppPalette.primaryBlueLight, AppPalette.primaryBlueDark],
    [AppPalette.accentCyan, AppPalette.primaryBlue],
    [AppPalette.successColor, AppPalette.accentCyan],
    [AppPalette.accentGold, AppPalette.errorText],
  ];
  static ClassThumb of(String key) {
    final index = key.codeUnits.fold<int>(0, (sum, unit) => sum + unit) % _gradients.length;
    return ClassThumb(_icons[key] ?? Icons.menu_book_outlined, _gradients[index]);
  }
}
