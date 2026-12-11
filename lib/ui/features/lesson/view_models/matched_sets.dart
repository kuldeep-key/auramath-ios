// QST-31 (Q1) — matched sets, drawn in code from the problem's own
// numbers (§6.4.3, §6.4.4). Pure logic: the two counts, how many pair one
// to one, how many are left over and on which side; the count-match guard;
// and the screen-reader description built from the same numbers, which
// never states the leftover count before the child answers.
//
// The OBJECT ART (the real cup/plate illustration) is Apoorv's library and
// is not available yet (QST-10). The drawing takes a glyph string per set;
// the caller passes the emoji placeholder (itemPic) until the art lands.

/// The build-up stages, in Julia's order (§6.4.3): the first set, then the
/// second, then the one-to-one lines, then the extras circled. The circle
/// (and its count) only shows after the child answers, or in a worked
/// example.
enum MatchedStage { firstSet, secondSet, pairingLines, extrasCircled }

const matchedStageOrder = [
  MatchedStage.firstSet,
  MatchedStage.secondSet,
  MatchedStage.pairingLines,
  MatchedStage.extrasCircled,
];

/// Two sets matched one to one. [a] is the first set drawn, [b] the second.
class MatchedSets {
  const MatchedSets({required this.a, required this.b});

  final int a;
  final int b;

  /// How many pair one to one.
  int get paired => a < b ? a : b;

  /// How many are left over (the difference, the answer to "how many more").
  int get extras => (a - b).abs();

  /// Which set has the extras: 'a', 'b', or 'none' when the sets are equal.
  String get extrasSide => a == b
      ? 'none'
      : a > b
      ? 'a'
      : 'b';
}

/// The count-match guard (QST-31): a matched-sets picture must draw exactly
/// the problem's numbers. [drawnA]/[drawnB] are what the drawing would
/// render. A problem whose picture would not match its numbers must not be
/// served — the serving path asserts this with [matchedSetsMatch].
bool matchedSetsMatch(MatchedSets m, {required int drawnA, required int drawnB}) =>
    drawnA == m.a && drawnB == m.b;

/// The screen-reader description, built from the numbers (QST-31, §6.3 SR
/// rule). It never states the leftover count before the child answers:
/// before [revealed] it says "some", after it gives the number.
///
/// [objA]/[objB] are the plural object words ("cups", "plates").
String matchedSetsDescription(
  MatchedSets m, {
  required String objA,
  required String objB,
  required MatchedStage stage,
  bool revealed = false,
}) {
  final first = '${m.a} $objA. ${m.b} $objB.';
  if (stage == MatchedStage.firstSet) return '${m.a} $objA.';
  if (stage == MatchedStage.secondSet) return first;
  // which object is the larger set (holds the extras)
  final moreObj = m.a >= m.b ? objA : objB;
  final fewerObj = m.a >= m.b ? objB : objA;
  final fewer = fewerSingular(fewerObj);
  final more = fewerSingular(moreObj);
  final pairLine = 'Each $fewer is paired with a $more.';
  if (stage == MatchedStage.pairingLines) return '$first $pairLine';
  // extras circled: the count only once the child has answered
  final count = revealed ? '${m.extras}' : 'Some';
  final verb = revealed && m.extras == 1 ? 'has' : 'have';
  return '$first $pairLine $count $moreObj $verb no $fewer; they are circled.';
}

/// A naive singular of a plural object word for the SR line ("cups"→"cup").
/// Content words come pluralized; this only trims a trailing 's'.
String fewerSingular(String plural) =>
    plural.endsWith('s') ? plural.substring(0, plural.length - 1) : plural;
