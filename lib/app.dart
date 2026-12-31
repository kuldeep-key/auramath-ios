import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'data/services/voice.dart' show CharacterVoice, LessonVoice, TimedVoice;
import 'deps.dart';
import 'l10n/app_localizations.dart';
import 'routing/paths.dart';
import 'routing/router.dart';
import 'ui/core/parts/speak_button.dart';
import 'ui/core/theme/app_theme.dart';

class AuraApp extends StatefulWidget {
  const AuraApp({super.key, required this.deps, this.initialLocation});

  final Deps deps;

  /// For tests: start somewhere other than `/`.
  final String? initialLocation;

  @override
  State<AuraApp> createState() => _AuraAppState();
}

class _AuraAppState extends State<AuraApp> {
  late final GoRouter _router = buildRouter(
    widget.deps,
    initialLocation: widget.initialLocation,
  );

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Back in the foreground: send anything the outbox is still holding.
    _lifecycle = AppLifecycleListener(onResume: widget.deps.sessions.syncNow);
    _router.routerDelegate.addListener(_lockOnLeave);
  }

  /// Leaving the grown-up area locks it again (ACC-07). The child picker
  /// is the grown-up's too, once a child is chosen.
  void _lockOnLeave() {
    final loc = _router.routerDelegate.currentConfiguration.uri.path;
    if (!Paths.isGrownUp(loc) && loc != Paths.kids) {
      // Quietly: telling the router here makes it check again the address
      // it last reported, which can still be the child picker when the
      // child's first screen waited on the network. The picker is locked by
      // now, so the child just chosen was sent to the passcode.
      widget.deps.account.lockGrownUps(tell: false);
    }
  }

  @override
  void dispose() {
    _router.routerDelegate.removeListener(_lockOnLeave);
    _lifecycle.dispose();
    _router.dispose();
    super.dispose();
  }

  void _stopVoice() => unawaited(widget.deps.voice.stop());

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'Auramath',
    theme: buildAuraTheme(),
    routerConfig: _router,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    debugShowCheckedModeBanner: false,
    // Large text is honoured up to 1.3×; past that the child's screens stop
    // fitting. Every screen still scrolls rather than clips.
    builder: (context, child) => ReadAloud(
      // the speaker on every child screen (NFR-06)
      say: widget.deps.voice.say,
      // Grandpa Bramble's lines in his own voice
      sayAs: switch (widget.deps.voice) {
        final CharacterVoice v => v.sayAs,
        _ => null,
      },
      stop: _stopVoice,
      wake: switch (widget.deps.voice) {
        final LessonVoice v => v.beginLesson,
        _ => null,
      },
      speaking: widget.deps.voice.speaking,
      reading: switch (widget.deps.voice) {
        final TimedVoice timed => timed.reading,
        _ => null,
      },
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: child!,
      ),
    ),
  );
}
