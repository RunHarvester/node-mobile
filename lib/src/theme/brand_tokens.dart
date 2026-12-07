import 'package:material_ui/material_ui.dart';

/// Control Center tokens of the desktop app (`crates/rh-node-app/src/theme.rs`), light and dark.
@immutable
class BrandTokens extends ThemeExtension<BrandTokens> {
  const BrandTokens({
    required this.canvas,
    required this.surface,
    required this.raised,
    required this.sunken,
    required this.hover,
    required this.pressed,
    required this.text,
    required this.text2,
    required this.text3,
    required this.textOff,
    required this.border,
    required this.borderStrong,
    required this.divider,
    required this.brand,
    required this.brandSoft,
    required this.brandActive,
    required this.accent,
    required this.onBrand,
    required this.ok,
    required this.okBg,
    required this.okSolid,
    required this.warn,
    required this.warnBg,
    required this.err,
    required this.errBg,
    required this.errSolid,
    required this.info,
    required this.infoBg,
    required this.chartDown,
    required this.chartUp,
    required this.idle,
    required this.track,
    required this.knob,
    required this.shadow,
    required this.shadowSoft,
    required this.cardTop,
    required this.cardBottom,
    required this.brandHi,
    required this.brandLo,
  });

  /// The red of the logo mark; identical in both themes.
  static const logoMark = Color(0xfff0152a);

  // Rounder than the desktop's 4/6/8/10 for a phone, but not bubbly: 12 / 16 / 20.
  static const radiusBadge = 6.0;
  static const radiusControl = 12.0;
  static const radiusCard = 16.0;
  static const radiusOverlay = 16.0;
  static const radiusHero = 20.0;

  static const textBody = 14.0;
  static const textNote = 13.0;
  static const textTechnical = 12.0;
  static const textLabel = 11.0;
  static const textSection = 16.0;

  final Color canvas, surface, raised, sunken, hover, pressed;
  final Color text, text2, text3, textOff;
  final Color border, borderStrong, divider;
  final Color brand, brandSoft, brandActive, accent, onBrand;
  final Color shadow, shadowSoft;

  /// Card surfaces fade from `cardTop` to `cardBottom`; the primary button from `brandHi` to `brandLo`.
  final Color cardTop, cardBottom, brandHi, brandLo;
  final Color ok, okBg, okSolid, warn, warnBg, err, errBg, errSolid, info, infoBg;

  /// Live chart series, kept apart from the brand red so red can mean an error.
  final Color chartDown, chartUp;
  final Color idle, track, knob;

  static const light = BrandTokens(
    canvas: Color(0xfff7f8fa),
    surface: Color(0xffffffff),
    raised: Color(0xffffffff),
    sunken: Color(0xfff7f8fa),
    hover: Color(0xfff3f4f6),
    pressed: Color(0xffebecef),
    text: Color(0xff0e1118),
    text2: Color(0xff626875),
    text3: Color(0xff737987),
    textOff: Color(0xffa8adb7),
    border: Color(0xffe5e7eb),
    borderStrong: Color(0xffd2d4d9),
    divider: Color(0xffebecef),
    brand: Color(0xffc40828),
    brandSoft: Color(0xfffff1f3),
    brandActive: Color(0xff98031e),
    accent: Color(0xffb40423),
    onBrand: Color(0xffffffff),
    ok: Color(0xff087a3e),
    okBg: Color(0xffecfdf3),
    okSolid: Color(0xff12b053),
    warn: Color(0xffb54708),
    warnBg: Color(0xfffff6ed),
    err: Color(0xffb42318),
    errBg: Color(0xfffef3f2),
    errSolid: Color(0xffd92d20),
    info: Color(0xff176ba6),
    infoBg: Color(0xffeff8ff),
    chartDown: Color(0xff2563eb),
    chartUp: Color(0xff475569),
    idle: Color(0xffa8adb7),
    track: Color(0xffd2d4d9),
    knob: Color(0xffffffff),
    shadow: Color(0x14101828),
    shadowSoft: Color(0x09101828),
    cardTop: Color(0xffffffff),
    cardBottom: Color(0xfff3f4f7),
    brandHi: Color(0xffe0183c),
    brandLo: Color(0xffb50626),
  );

  static const dark = BrandTokens(
    canvas: Color(0xff0a0e14),
    surface: Color(0xff11161d),
    raised: Color(0xff1a212b),
    sunken: Color(0xff0b0f15),
    hover: Color(0xff1c232d),
    pressed: Color(0xff232b36),
    text: Color(0xfff5f6f8),
    text2: Color(0xffb8bec8),
    text3: Color(0xff8a93a1),
    textOff: Color(0xff626b78),
    border: Color(0xff29313c),
    borderStrong: Color(0xff3a4451),
    divider: Color(0xff1d242e),
    brand: Color(0xffd8173a),
    brandSoft: Color(0x17d8173a),
    brandActive: Color(0xffa60622),
    accent: Color(0xffff647c),
    onBrand: Color(0xffffffff),
    ok: Color(0xff4ade80),
    okBg: Color(0x2136c76c),
    okSolid: Color(0xff36c76c),
    warn: Color(0xfffdba74),
    warnBg: Color(0x24f59e0b),
    err: Color(0xfffda29b),
    errBg: Color(0x24f25f5c),
    errSolid: Color(0xffb4232d),
    info: Color(0xff60a5fa),
    infoBg: Color(0x244da3ff),
    chartDown: Color(0xff60a5fa),
    chartUp: Color(0xffe2e8f0),
    idle: Color(0xff626b78),
    track: Color(0xff3a4451),
    knob: Color(0xfff5f6f8),
    shadow: Color(0x6b000000),
    shadowSoft: Color(0x38000000),
    cardTop: Color(0xff1b232e),
    cardBottom: Color(0xff12171f),
    brandHi: Color(0xffee2a4d),
    brandLo: Color(0xffc40f2e),
  );

  LinearGradient get cardGradient => LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [cardTop, cardBottom]);

  LinearGradient get brandGradient => LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [brandHi, brandLo]);

  static BrandTokens of(BuildContext context) => Theme.of(context).extension<BrandTokens>()!;

  // The tokens are constants; the two themes are never interpolated.
  @override
  BrandTokens copyWith() => this;

  @override
  BrandTokens lerp(ThemeExtension<BrandTokens>? other, double t) => t < 0.5 ? this : (other as BrandTokens? ?? this);
}
