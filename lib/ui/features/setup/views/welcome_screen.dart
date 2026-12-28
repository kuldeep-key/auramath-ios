import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../routing/paths.dart';
import '../../../core/parts/aura_button.dart';
import '../../../core/motion/motion.dart';
import '../../../core/parts/aura_page.dart';
import '../../../core/theme/tokens.dart';
import 'setup_parts.dart';

/// Welcome (643:2). "Try a free check first" is left out: the free check
/// isn't built this term.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, this.town = false});

  /// The town game (the v5 demo's welcome): its words and button.
  final bool town;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return AuraPage(
      top: const AuraTopBar(fallback: Paths.open),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Float(child: KidAvatar(size: 130, asset: kidBoy)),
              Float(
                delay: Duration(milliseconds: 500),
                child: KidAvatar(size: 100, asset: kidGirl),
              ),
            ],
          ),
          const SizedBox(height: 50),
          Semantics(
            header: true,
            child: Text(
              town ? 'Welcome to Auramath' : l.setupWelcomeTitle,
              textAlign: TextAlign.center,
              style: AuraText.hero,
            ),
          ),
          const SizedBox(height: 22),
          Text(
            town
                ? 'Auramath is math practice your child plays as a town '
                      'game. Set it up in under a minute.'
                : l.setupWelcomeBody,
            textAlign: TextAlign.center,
            style: AuraText.subtitle,
          ),
          const SizedBox(height: 16),
        ],
      ),
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuraButton(
            label: town ? 'Set up for my child' : l.setupGetStarted,
            color: AuraButtonColor.blue,
            onPressed: () => context.push(Paths.setupName),
          ),
          const SizedBox(height: 12),
          AuraLink(
            label: l.setupHaveAccount,
            onPressed: () => context.push(Paths.signIn),
          ),
        ],
      ),
    );
  }
}
