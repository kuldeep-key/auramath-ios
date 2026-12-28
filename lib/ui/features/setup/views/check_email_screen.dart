import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/account_repository.dart';
import '../../../../data/services/api.dart';
import '../../../../deps.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../routing/paths.dart';
import '../../../core/motion/motion.dart';
import '../../../core/parts/aura_button.dart';
import '../../../core/parts/aura_page.dart';
import '../../../core/parts/aura_text_field.dart';
import '../../../core/parts/aura_toast.dart';
import '../../../core/theme/tokens.dart';
import '../finish_setup.dart';
import 'setup_parts.dart';

/// CheckEmail (653:144), for setup and for sign-in. The emailed link opens
/// the app at `/auth/verify`, which signs in (or, mid-setup, hands its
/// [token] back here to finish setup). Where the server sends a code too
/// (`emailCode`), it can be typed here instead: the link may open on
/// another device. A dev server's link comes back in the reply:
/// [devToken] offers to follow it without a mailbox.
class CheckEmailScreen extends StatefulWidget {
  const CheckEmailScreen({
    super.key,
    required this.deps,
    required this.fromSetup,
    this.email,
    this.devToken,
    this.token,
  });

  final Deps deps;
  final bool fromSetup;

  /// Where the email went; the code needs it.
  final String? email;
  final String? devToken;

  /// A link to follow at once.
  final String? token;

  @override
  State<CheckEmailScreen> createState() => _CheckEmailScreenState();
}

class _CheckEmailScreenState extends State<CheckEmailScreen> {
  bool _busy = false;
  String? _error;
  final _code = TextEditingController();

  /// Whether this server sends a code; no code field until it says so.
  late final Future<bool> _codes = widget.email == null
      ? Future.value(false)
      : widget.deps.account.authConfig().then((c) => c.emailCode);

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _useCode() => _run(() async {
    final code = _code.text.replaceAll(RegExp(r'\D'), '');
    if (code.length != 6) {
      throw ApiException(AppLocalizations.of(context)!.setupCodeSix);
    }
    await widget.deps.account.verifyEmailCode(widget.email!, code);
    await _done();
  });

  @override
  void initState() {
    super.initState();
    // the emailed link opened the app; or a dev server sent the link back
    // (a listed tester, or a laptop): follow it at once, no mailbox needed
    final token = widget.token ?? widget.devToken;
    if (token != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _follow(token));
    }
  }

  /// "Send it again": the same link request SignIn made, to the same
  /// address.
  void _sendAgain() => _run(() async {
    final l = AppLocalizations.of(context)!;
    await widget.deps.account.sendEmailLink(widget.email!);
    if (mounted) AuraToast.show(context, l.setupSentAgain, icon: Icons.send);
  });

  Future<void> _done() async {
    if (mounted) {
      AuraToast.show(context, AppLocalizations.of(context)!.setupSignedIn);
    }
    if (widget.fromSetup) {
      await finishSetup(context, widget.deps);
    } else if (mounted) {
      context.go(Paths.kids);
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _follow(String token) => _run(() async {
    await widget.deps.account.verifyEmailLink(token);
    await _done();
  });

  /// "I tapped the link": the link signs in by itself when it opens here,
  /// so either that has happened, or it hasn't opened on this phone.
  void _tapped() => _run(() async {
    if (widget.deps.account.role != Role.parent) {
      throw ApiException(AppLocalizations.of(context)!.setupLinkNotYet);
    }
    await _done();
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final name = childName(context, widget.deps.account.draft.name);
    return AuraPage(
      top: AuraTopBar(
        fallback: widget.fromSetup ? Paths.setupSave : Paths.signIn,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuraHeading(
            title: l.setupCheckTitle,
            subtitle: widget.email == null
                ? l.setupCheckBody
                : l.setupCheckBodyTo(widget.email!),
          ),
          const SizedBox(height: 4),
          // the prototype's envelope: 130 pt, radius 34, floating (3 s)
          Center(
            child: Float(
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  color: AuraColors.yellowTint,
                  borderRadius: BorderRadius.circular(34),
                ),
                child: const Icon(
                  Icons.mark_email_unread_rounded,
                  size: 76,
                  color: AuraColors.yellowInk,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (widget.email != null) ...[
            AuraButton(
              label: l.setupSendAgain,
              color: AuraButtonColor.white,
              onPressed: _busy ? null : _sendAgain,
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: AuraLink(
                label: l.setupWrongEmail,
                onPressed: () => context.canPop()
                    ? context.pop()
                    : context.go(
                        widget.fromSetup ? Paths.setupSave : Paths.signIn,
                      ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          FutureBuilder(
            future: _codes,
            builder: (context, snap) => snap.data != true
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 10,
                      children: [
                        AuraTextField(
                          label: l.setupCodeLabel,
                          controller: _code,
                          keyboardType: TextInputType.number,
                          autofillHints: const [AutofillHints.oneTimeCode],
                          onSubmitted: (_) => _useCode(),
                        ),
                        AuraButton(
                          label: l.setupCodeUse,
                          color: AuraButtonColor.white,
                          onPressed: _busy ? null : _useCode,
                        ),
                      ],
                    ),
                  ),
          ),
          if (_busy)
            Row(
              children: [
                const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.fromSetup
                        ? sentence(l.setupSaving(name))
                        : l.setupVerifying,
                    style: AuraText.body,
                  ),
                ),
              ],
            ),
          if (_error != null) ErrorNote(_error!),
        ],
      ),
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.devToken != null) ...[
            AuraButton(
              label: l.setupDevLink,
              color: AuraButtonColor.white,
              onPressed: _busy ? null : () => _follow(widget.devToken!),
            ),
            const SizedBox(height: 12),
          ],
          AuraButton(
            label: l.setupTappedLink,
            color: AuraButtonColor.blue,
            onPressed: _busy ? null : _tapped,
          ),
        ],
      ),
    );
  }
}
