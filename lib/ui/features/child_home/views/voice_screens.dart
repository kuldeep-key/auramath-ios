import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../routing/paths.dart';
import '../../../core/motion/motion.dart';
import '../../../core/parts/aura_button.dart';
import '../../../core/parts/aura_page.dart';
import '../../../core/parts/ribbon.dart';
import '../../../core/theme/tokens.dart';
import 'play_moment.dart';

/// The phone is muted: the words stay on screen either way. Figma: Sound
/// (650:149). Pops with the contract's `prompt_answered` choice
/// (`sound_on` or `read_myself`) for the lesson to log.
class SoundScreen extends StatelessWidget {
  const SoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return _Notice(
      icon: Icons.volume_off_rounded,
      iconColor: AuraColors.blue,
      title: l.kidSoundOff,
      body: l.kidSoundOffBody,
      // the prototype's Sound: a still picture, no speaker (the sound is
      // off), the speaker icon before "Sound is on now"
      still: true,
      speaker: false,
      buttons: [
        AuraButton(
          label: l.kidSoundOn,
          leading: const Icon(
            Icons.volume_up_rounded,
            size: 25.6,
            color: AuraColors.buttonYellowText,
          ),
          onPressed: () => _leave(context, 'sound_on'),
        ),
        AuraButton(
          label: l.kidIllRead,
          color: AuraButtonColor.white,
          onPressed: () => _leave(context, 'read_myself'),
        ),
      ],
    );
  }
}

/// No voice installed, or the voice service failed (not muted: that is
/// [SoundScreen]). Figma: NoVoice (659:39).
class NoVoiceScreen extends StatelessWidget {
  const NoVoiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return _Notice(
      icon: Icons.record_voice_over_outlined,
      iconColor: AuraColors.yellowInk,
      title: l.kidVoiceResting,
      body: l.kidVoiceRestingBody,
      buttons: [
        AuraButton(
          label: l.kidOkLetsGo,
          onPressed: () => _leave(context, null),
        ),
      ],
    );
  }
}

/// Back to the lesson underneath; home when opened with nothing under it.
void _leave(BuildContext context, String? choice) =>
    context.canPop() ? context.pop(choice) : context.go(Paths.home);

/// A notice in the child's blue world (audit 1 Dec, restyle only): the
/// picture in a white disc, the title on a ribbon, the line in white, and
/// the main action yellow, as on Home and the after-case screens.
class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.body,
    required this.buttons,
    this.still = false,
    this.speaker = true,
  });

  /// The picture holds still rather than floating.
  final bool still;

  /// A speaker to hear the screen's words.
  final bool speaker;

  final IconData icon;
  final Color iconColor;
  final String title;
  final String body;
  final List<Widget> buttons;

  Widget get picture => Container(
    width: 120,
    height: 120,
    decoration: BoxDecoration(
      color: AuraColors.white,
      shape: BoxShape.circle,
      border: Border.all(color: AuraColors.navy, width: 3),
      boxShadow: const [
        BoxShadow(color: AuraColors.navy, offset: Offset(0, 5)),
      ],
    ),
    child: Icon(icon, size: 64, color: iconColor),
  );

  @override
  Widget build(BuildContext context) => AuraPage(
    play: true,
    say: speaker ? '$title $body' : null,
    body: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 18,
      children: [
        if (still) picture else Float(child: picture),
        Semantics(header: true, child: Ribbon(text: title)),
        PlayLine(body),
      ],
    ),
    bottom: ButtonStack(buttons),
  );
}
