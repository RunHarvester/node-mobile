import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Lucide icons (24 px grid, 2 px stroke) shared with the desktop app: `assets/icons/<name>.svg`, painted in one colour.
class AppIcon extends StatelessWidget {
  const AppIcon(this.name, {super.key, this.size = 16, required this.color});

  final String name;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/icons/$name.svg',
    width: size,
    height: size,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
  );
}

/// Names of the icon files.
abstract final class Ic {
  static const activity = 'activity';
  static const alert = 'alert';
  static const arc = 'arc';
  static const battery = 'battery';
  static const bell = 'bell';
  static const check = 'check';
  static const chevronRight = 'chevronright';
  static const clock = 'clock';
  static const close = 'close';
  static const coin = 'coin';
  static const copy = 'copy';
  static const down = 'down';
  static const edit = 'edit';
  static const external = 'external';
  static const gauge = 'gauge';
  static const globe = 'globe';
  static const home = 'home';
  static const info = 'info';
  static const layers = 'layers';
  static const lock = 'lock';
  static const logo = 'logo';
  static const logout = 'logout';
  static const more = 'more';
  static const power = 'power';
  static const refresh = 'refresh';
  static const shield = 'shield';
  static const sliders = 'sliders';
  static const smartphone = 'smartphone';
  static const trash = 'trash';
  static const up = 'up';
  static const userPlus = 'userplus';
  static const users = 'users';
  static const wifi = 'wifi';
}
