import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/account_repository.dart';
import '../../../../data/repositories/family_repository.dart';
import '../../../../data/repositories/grown_up_repository.dart';
import '../../../../data/services/api.dart';
import '../../../../data/services/device_lock.dart';
import '../../../../data/services/sound_effects.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../routing/paths.dart';
import '../../../core/motion/motion.dart';
import '../../../core/parts/aura_page.dart';
import '../../../core/parts/code_boxes.dart';
import '../../../core/parts/keypad.dart';
import '../../../core/theme/tokens.dart';
import 'parts.dart';

enum _Mode { enter, choose, confirm }

/// GPass (652:173): Face ID first if the grown-up chose it, then the
/// family passcode. With none set yet, or after "Forgot passcode?" and a
/// fresh sign-in, the same keypad chooses one (typed twice).
class PasscodeScreen extends StatefulWidget {
  const PasscodeScreen({
    super.key,
    required this.account,
    required this.family,
    required this.repo,
    required this.deviceLock,
    this.to,
  });

  final AccountRepository account;
  final FamilyRepository family;
  final GrownUpRepository repo;
  final DeviceLock deviceLock;

  /// Where to go once unlocked.
  final String? to;

  @override
  State<PasscodeScreen> createState() => _PasscodeScreenState();
}

class _PasscodeScreenState extends State<PasscodeScreen> {
  /// Goes up on each wrong passcode: the boxes shake (`.codebox.shake`).
  int _shake = 0;

  int? _length;
  Object? _loadError;
  DateTime? _lockedUntil;
  bool _reset = false;
  _Mode _mode = _Mode.enter;
  String _typed = '';
  String _beforeCheck = '';
  String? _first;
  String? _message;
  bool _busy = false;
  int _pad = 0;

  AppLocalizations get _l => AppLocalizations.of(context)!;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final status = await widget.family.passcodeStatus();
      final reset = await widget.repo.passcodeResetReady(widget.account.bearer);
      if (!mounted) return;
      setState(() {
        _length = status.length;
        _reset = status.set && reset;
        _mode = !status.set || _reset ? _Mode.choose : _Mode.enter;
        _lockedUntil = status.lockedUntil == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(status.lockedUntil!);
        _message = _lockedMessage();
      });
      if (_mode == _Mode.enter && widget.account.useFaceId) await _faceId();
    } on ApiException catch (e) {
      if (mounted) setState(() => _loadError = e);
    }
  }

  String? _lockedMessage() => _lockedUntil == null
      ? null
      : _l.guPassLocked(TimeOfDay.fromDateTime(_lockedUntil!).format(context));

  Future<void> _faceId() async {
    if (await widget.deviceLock.unlock(_l.guFaceIdReason)) {
      _open();
    } else if (mounted) {
      // the prototype's FaceFail, said where the passcode is typed
      setState(() => _message = _l.guFaceFail);
    }
  }

  void _open() {
    if (!mounted) return;
    widget.account.unlockGrownUps();
    context.go(widget.to ?? Paths.grownUps);
  }

  void _changed(String v) {
    setState(() {
      if (v.isEmpty) _beforeCheck = _typed;
      _typed = v;
      if (v.isNotEmpty) _message = null;
    });
    if (v.length == _length) _full(v);
  }

  /// The prototype's bindCode: a full code waits 250 ms, so the last
  /// digit shows, then it is checked.
  static const fullPause = Duration(milliseconds: 250);

  Future<void> _full(String v) async {
    final pad = _pad;
    await Future<void>.delayed(fullPause);
    if (mounted && pad == _pad && _typed == v) await _submit(v);
  }

  void _checked(String _) {
    if (_beforeCheck.length < _length!) {
      setState(() => _message = _l.guPassShort(_length!));
    }
  }

  /// Clears the boxes and the keypad.
  void _clear({String? message, bool shake = false}) {
    setState(() {
      _typed = '';
      _pad++;
      _message = message;
    });
    if (shake) {
      AuraHaptics.wrong();
      AuraSound.wrong();
      setState(() => _shake++);
    }
  }

  Future<void> _submit(String code) async {
    switch (_mode) {
      case _Mode.choose:
        _first = code;
        _mode = _Mode.confirm;
        _clear();
      case _Mode.confirm:
        if (code != _first) {
          _mode = _Mode.choose;
          _clear(message: _l.guPassMismatch, shake: true);
          return;
        }
        await _guard(() async {
          // a forgotten one is replaced by the server's reset, which needs
          // the fresh sign-in instead of the old passcode
          await (_reset
              ? widget.family.resetPasscode(code)
              : widget.family.setPasscode(code));
          await widget.repo.endPasscodeReset();
          _open();
        }, onFail: () => _mode = _Mode.choose);
      case _Mode.enter:
        await _guard(() async {
          if (await widget.family.checkPasscode(code)) {
            _open();
          } else {
            _clear(message: _l.guPassWrong, shake: true);
          }
        });
    }
  }

  Future<void> _guard(
    Future<void> Function() run, {
    VoidCallback? onFail,
  }) async {
    setState(() => _busy = true);
    try {
      await run();
    } on ApiException catch (e) {
      onFail?.call();
      if (e.status == 429) {
        await _load();
        _clear(message: _lockedMessage() ?? _l.guPassLockedSoon, shake: true);
      } else if (e.status == 404 && _mode == _Mode.enter) {
        // none set after all (a new family): choose one
        _mode = _Mode.choose;
        _clear();
      } else if (e.status == 403 && _reset) {
        _clear(message: _l.guPassResetBlocked);
      } else {
        _clear(message: ErrorNote.message(e, _l), shake: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = _l;
    final (title, subtitle) = switch (_mode) {
      _Mode.enter => (l.guPassTitle, l.guPassEnter),
      _Mode.choose => (
        _reset ? l.guPassNewTitle : l.guPassChooseTitle,
        l.guPassChooseBody(_length ?? 4),
      ),
      _Mode.confirm => (l.guPassConfirmTitle, l.guPassConfirmBody),
    };
    final length = _length;
    final page = AuraPage(
      // Back leaves the Family area. With a child chosen and the area
      // locked, the picker is behind this passcode too (PRV-06), so going
      // there would only come straight back here: the way out is the
      // child's Home.
      top: AuraTopBar(
        fallback:
            widget.account.childId != null && !widget.account.grownUpsUnlocked
            ? Paths.home
            : Paths.kids,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AuraHeading(title: title, subtitle: subtitle),
          if (_loadError != null)
            ErrorNote(_loadError!, onRetry: _load)
          else if (length == null)
            const Spinner()
          else ...[
            // a fixed height: CodeBoxes has no intrinsic size, which
            // AuraPage's body asks for
            SizedBox(
              height: 60,
              child: CodeBoxes(
                length: length,
                value: _typed,
                obscure: true,
                shake: _shake,
              ),
            ),
            const SizedBox(height: 14),
            if (_busy) const Center(child: Spinner()),
            // `#gpm`: the line under the boxes keeps its 22 pt
            SizedBox(
              width: double.infinity,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 22),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    _message ?? '',
                    textAlign: TextAlign.center,
                    style: AuraText.subtitle,
                  ),
                ),
              ),
            ),
            if (_mode == _Mode.enter) ...[
              Center(
                child: AuraLink(
                  label: l.guPassForgot,
                  onPressed: () => context.push(Paths.forgotPasscode),
                ),
              ),
              if (widget.account.useFaceId)
                Center(
                  child: AuraLink(label: l.guUseFaceId, onPressed: _faceId),
                ),
            ],
          ],
        ],
      ),
    );
    return Scaffold(
      backgroundColor: AuraColors.white,
      body: Column(
        children: [
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeBottom: true,
              child: page,
            ),
          ),
          if (length != null)
            IgnorePointer(
              ignoring: _busy,
              child: Keypad(
                key: ValueKey(_pad),
                maxDigits: length,
                onChanged: _changed,
                onCheck: _checked,
              ),
            ),
        ],
      ),
    );
  }
}
