import 'package:flutter/painting.dart';

/// The farm valley UI kit (Figma "Auramath farm valley UI kit", handoff
/// document 8, measured on demo build r53, 22 Dec 2026): the colours,
/// corners, lips and type of the layer of buttons, cards and sheets that
/// sits over the game. Names are the kit's own, as in its tokens.json.
abstract final class Fv {
  // ── colours ──
  /// Main colour: the main button, a selected outline.
  static const leaf = Color(0xFF2E7D32);

  /// Top of the main button's gradient.
  static const leafTop = Color(0xFF378639);

  /// The lip under green buttons; green words.
  static const leafLip = Color(0xFF1F5A22);

  /// A right answer, a done pill.
  static const leafSoft = Color(0xFFDDF3D6);

  /// The ring of a right answer.
  static const leafRing = Color(0xFF2E8C46);

  /// A picked choice, a selected tab.
  static const butter = Color(0xFFFFD45E);
  static const butterTop = Color(0xFFFFE59A);

  /// The lip and ring of a picked choice.
  static const butterLip = Color(0xFFD9A93A);

  /// An answer to look at again.
  static const butterSoft = Color(0xFFFFF6D6);

  /// The outline of an answer to look at again.
  static const amberLine = Color(0xFFB07D12);

  /// Top of cards, second buttons.
  static const creamHi = Color(0xFFFFFAF0);

  /// Cards; words on green.
  static const cream = Color(0xFFFFF6E6);

  /// Bottom of cards; wells.
  static const shade = Color(0xFFF7EAD2);

  /// A resting key, an off control, a track.
  static const creamEdge = Color(0xFFF3E4C8);

  /// The lip under cards and under an off main button.
  static const creamLip = Color(0xFFEAD9BC);

  /// The lip under second buttons and keys.
  static const creamLipStrong = Color(0xFFD8C39C);

  /// The outline of a field or an empty answer.
  static const line = Color(0xFF9A7C50);

  /// In-world signs only: the town plate, name signs.
  static const wood = Color(0xFFD79F63);
  static const woodTop = Color(0xFFE6B67F);
  static const woodLip = Color(0xFFA8743F);

  /// Main text; second text; placeholders and off keys.
  static const ink = Color(0xFF4A3016);
  static const ink2 = Color(0xFF6E5034);
  static const ink3 = Color(0xFF7E6034);

  /// The words of a deleting button (grown-up screens only).
  static const danger = Color(0xFFA8321F);

  /// The plate behind words over the night town.
  static const night = Color(0xFF2A2F55);

  /// Behind a building's picture in a card.
  static const pictureWell = Color(0xFFE3EFD6);

  /// The bars in a question, and the marks behind their words.
  static const barFirst = Color(0xFFFFC531);
  static const barSecond = Color(0xFF8FB7FF);
  static const barWhole = Color(0xFF7AD08A);
  static const markFirst = Color(0xFFFFF0C2);
  static const markSecond = Color(0xFFDCE8FF);
  static const markWhole = Color(0xFFDDF3D6);

  /// The blocks of a tap and count card: given, to tap, lit.
  static const blockGiven = Color(0xFF8FB7FF);
  static const blockTap = Color(0xFF7AD08A);
  static const blockLit = Color(0xFFFFD45E);

  /// The dim behind a card over the town.
  static const scrim = Color(0x734A3016);

  // ── corners ──
  static const rCard = 28.0;
  static const rSheet = 24.0;
  static const rControl = 20.0;
  static const rKey = 16.0;
  static const rMark = 8.0;

  // ── lips and shadows ──
  /// A card's two shadows: a soft drop and its cream lip.
  static const cardShadow = [
    BoxShadow(color: Color(0x1F4A3420), offset: Offset(0, 6), blurRadius: 16),
    BoxShadow(color: creamLip, offset: Offset(0, 4)),
  ];

  /// A bottom sheet's shadows.
  static const sheetShadow = [
    BoxShadow(color: Color(0x2E4A3420), offset: Offset(0, 8), blurRadius: 24),
    BoxShadow(color: creamLip, offset: Offset(0, 4)),
  ];

  /// A card's face: creamHi at the top to cream at the foot.
  static const cardFace = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [creamHi, cream],
  );

  /// A card on the map, a sheet: creamHi to shade.
  static const sheetFace = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [creamHi, shade],
  );

  static const greenFace = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [leafTop, leaf],
  );

  static const butterFace = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [butterTop, butter],
  );

  static const woodFace = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [woodTop, wood],
  );

  // ── spacing ──
  static const s4 = 4.0, s6 = 6.0, s8 = 8.0, s12 = 12.0;
  static const s16 = 16.0, s20 = 20.0, s24 = 24.0, s32 = 32.0;

  // ── type: Nunito ──
  static TextStyle _t(
    double size,
    double line,
    int weight, {
    Color color = ink,
  }) => TextStyle(
    fontFamily: 'Nunito',
    fontSize: size,
    height: line / size,
    color: color,
    decoration: TextDecoration.none,
    fontWeight: FontWeight.values[(weight ~/ 100) - 1],
    fontVariations: [FontVariation('wght', weight.toDouble())],
  );

  /// "Finished!" only. Black 40 / 44.
  static final display = _t(40, 44, 900);

  /// The wordmark. Black 44 / 50, leaf.
  static final wordmark = _t(44, 50, 900, color: leaf);

  /// Digits in the answer box. Black 34 / 40.
  static final answer = _t(34, 40, 900);

  /// Sheet and screen titles. Black 26 / 32.
  static final title = _t(26, 32, 900);

  /// Digits on the number pad. Black 26 / 32.
  static final key = _t(26, 32, 900);

  /// The question and its answer sentence. ExtraBold 22 / 30.
  static final question = _t(22, 30, 800);

  /// The same two when space is short. ExtraBold 19 / 25.
  static final questionSmall = _t(19, 25, 800);

  /// Bramble and the townspeople. ExtraBold 20 / 26.
  static final speech = _t(20, 26, 800);

  /// Button labels. ExtraBold 20 / 24.
  static final button = _t(20, 24, 800);

  /// Card names, row titles, tips. Black 18 / 24.
  static final heading = _t(18, 24, 900);

  /// Longer text, grown-up screens. Bold 16 / 24.
  static final body = _t(16, 24, 700);

  /// Tabs, chips, labels under icons. ExtraBold 16 / 20.
  static final label = _t(16, 20, 800);

  /// The smallest text allowed. Bold 14 / 18.
  static final small = _t(14, 18, 700);
}
