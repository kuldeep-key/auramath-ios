import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../routing/paths.dart';
import '../../../core/motion/motion.dart';
import '../../../core/parts/aura_button.dart';
import '../../../core/parts/aura_page.dart';
import '../../../core/parts/avatar.dart';
import '../../../core/parts/ribbon.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/parts/journey_art.dart';
import 'play_icon_button.dart';

/// The child's home (JRN-02): their look and name small at the top (tap:
/// the Me screen), the Family area lock, their tutor large with its spoken
/// greeting (never the child's name, NFR-08), Keep going, and the Trail and
/// Badges tiles while their switches are on, and My casebook (REW-15). Figma: Home (649:2).
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.name,
    required this.grownUps,
    this.trail = true,
    this.badges = true,
    this.casebook = false,
    this.play = Paths.lessonNext,
    this.townPath,
    this.moment,
    this.avatar,
    this.lookId,
    this.world = 'detective',
    this.tutorId,
    this.tutorKind = 'grown_up_teacher',
    this.greeting,
    this.onGreet,
  });

  /// The child's look (`look_01` to `look_08`); with none, the avatar.
  final String? lookId;
  final String world;

  /// The child's tutor and its greeting (`line.home.greeting`, filled);
  /// none: the detective portrait, as before tutors.
  final String? tutorId;
  final String tutorKind;
  final String? greeting;

  /// Speaks the greeting: as Home opens ([tapped] false), and when the
  /// child taps the tutor (TTR-03).
  final void Function({required bool tapped})? onGreet;

  /// The detective the child picked (ACC-12); the portrait until then. The
  /// small one opens the picker.
  final String? avatar;

  /// The child's name; null shows the portrait alone.
  final String? name;

  /// Where the lock goes: the picker on a grown-up's phone, sign-in on the
  /// child's own phone.
  final String grownUps;

  /// My trail and My badges, each behind its flag (`trail`,
  /// `mastery_badges`).
  final bool trail;
  final bool badges;

  /// My casebook (REW-15), behind `casebook`: beside the other two where
  /// there is room, else under them; Home is whole without it.
  final bool casebook;

  /// Where Keep going leads: the next case, or Choose today (LES-14).
  final String play;

  /// The build-loop town (QST build_loop, dev slice): a flagged entry. Null
  /// (flag off) renders nothing, so Home is unchanged.
  final String? townPath;

  /// What to celebrate on arriving (REW-01's session badge), in place of
  /// some of the big portrait.
  final Widget? moment;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.greeting != null) widget.onGreet?.call(tapped: false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final HomeScreen(
      :avatar,
      :name,
      :grownUps,
      :trail,
      :badges,
      :casebook,
      :play,
      :moment,
      :lookId,
      :world,
      :tutorId,
      :greeting,
    ) = widget;
    // REW-15: with the casebook's tile under the other two, a small phone
    // at large text has no room for the full-size figure: it shrinks, so
    // the greeting stays whole above Keep going (NFR-04). The buttons'
    // pictures over their words (JRN-02) take a little of that room.
    final small =
        casebook &&
        MediaQuery.sizeOf(context).height < 700 &&
        MediaQuery.textScalerOf(context).scale(1) > 1;
    Widget me(double size) => lookId == null
        ? AvatarDisc(avatar: avatar, size: size)
        : LookPortrait(lookId: lookId, world: world, size: size);
    return AuraPage(
      play: true,
      say: greeting ?? l.readyForNewCase,
      top: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            Tooltip(
              message: lookId == null ? l.kidPickAvatar : l.kidMe,
              child: Semantics(
                button: true,
                child: GestureDetector(
                  key: const Key('pickAvatar'),
                  behavior: HitTestBehavior.opaque,
                  // JRN-02: their own look opens the Me screen
                  onTap: () =>
                      context.push(lookId == null ? Paths.avatar : Paths.me),
                  child: SizedBox.square(dimension: 56, child: me(52)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                name ?? '',
                overflow: TextOverflow.ellipsis,
                style: AuraText.kidName,
              ),
            ),
            PlayIconButton(
              // never a padlock on a child's screen (BAN-05)
              icon: Icons.supervisor_account_rounded,
              tooltip: l.kidForGrownUps,
              onPressed: () => context.go(grownUps),
            ),
          ],
        ),
      ),
      // the prototype's Home: the tutor large and its greeting on the
      // ribbon under it (no bubble: one line, not two)
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: moment == null ? 14 : 12,
        children: [
          if (tutorId != null)
            Semantics(
              button: true,
              label: greeting ?? l.readyForNewCase,
              excludeSemantics: true,
              child: GestureDetector(
                key: const Key('tutor'),
                onTap: () => widget.onGreet?.call(tapped: true),
                child: TutorFigure(
                  tutorId: tutorId,
                  kind: widget.tutorKind,
                  world: world,
                  size: moment != null ? 110 : (small ? 150 : 220),
                ),
              ),
            )
          else
            Float(child: me(moment != null ? 120 : (small ? 140 : 210))),
          ?moment,
          Ribbon(text: greeting ?? l.readyForNewCase),
        ],
      ),
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          AuraButton(
            label: l.keepGoing,
            // the prototype's play mark sits before the words
            leading: const Icon(
              Icons.play_arrow_rounded,
              size: 26,
              color: AuraColors.buttonYellowText,
            ),
            onPressed: () => context.go(play),
          ),
          if (widget.townPath case final town?)
            AuraButton(
              key: const Key('visitTown'),
              label: l.kidVisitTown,
              color: AuraButtonColor.white,
              leading: const Icon(Icons.location_city_rounded, size: 24),
              onPressed: () => context.push(town),
            ),
          // Every child button has its picture (JRN-02, audit 1 Dec): beside
          // the words in a full-width button or where there is room (iPad),
          // above them in a half-width button on a phone.
          if (trail || badges || casebook)
            LayoutBuilder(
              builder: (context, c) {
                final roomy = c.maxWidth >= 420;
                final tiles = [
                  if (trail)
                    (
                      key: null,
                      label: l.kidMyTrail,
                      icon: Icons.route_rounded,
                      to: Paths.trail,
                    ),
                  if (badges)
                    (
                      key: null,
                      label: l.kidMyBadges,
                      icon: Icons.military_tech_rounded,
                      to: Paths.badges,
                    ),
                  if (casebook)
                    (
                      key: const Key('casebookTile'),
                      label: l.kidMyCasebook,
                      icon: Icons.auto_stories_rounded,
                      to: Paths.casebook,
                    ),
                ];
                Widget tile(
                  ({Key? key, String label, IconData icon, String to}) t, {
                  required bool half,
                }) => AuraButton(
                  key: t.key,
                  label: t.label,
                  icon: t.icon,
                  iconAbove: half && !roomy,
                  color: AuraButtonColor.white,
                  onPressed: () => context.push(t.to),
                );
                // three side by side only where each keeps its width (an
                // iPad); on a phone the third goes under the first two
                Widget row(List<Widget> ts) => Row(
                  spacing: 10,
                  children: [for (final t in ts) Expanded(child: t)],
                );
                final half = tiles.length > 1;
                if (tiles.length < 3 || c.maxWidth >= 3 * 140 + 20) {
                  return row([for (final t in tiles) tile(t, half: half)]);
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    row([
                      for (final t in tiles.sublist(0, 2)) tile(t, half: true),
                    ]),
                    tile(tiles[2], half: false),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}
