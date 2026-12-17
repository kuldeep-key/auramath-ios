import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/models/child_settings.dart';
import '../../../../data/repositories/child_settings_repository.dart';
import '../../../../data/repositories/family_repository.dart';
import '../../../../data/repositories/grown_up_repository.dart';
import '../../../../data/repositories/report_email_repository.dart';
import '../../../../data/services/api.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../routing/paths.dart';
import '../../../core/parts/aura_page.dart';
import '../../../core/parts/aura_sheet.dart';
import '../../../core/parts/aura_toast.dart';
import '../../../core/parts/choice_tile.dart';
import 'parts.dart';
import 'report_email_card.dart';

/// What Settings shows: each child with their settings from the server
/// (offline, what this phone kept), and this phone's own.
typedef _SettingsData = ({
  List<(Child, ChildSettings?)> children,
  LessonPrefs prefs,
});

/// Settings (652:75, Figma 1046:7536): each child's time each day and
/// read-aloud, kept on the server so every family phone has them (PAR-05);
/// this phone's bigger pad; the family's report email; and Report a
/// problem (PAR-13). Time each day opens a picker sheet; the rest are
/// switches; each change says Saved. The family, rights and sign-out rows
/// live on the Family area (GHome).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.family,
    required this.repo,
    required this.email,
    required this.settings,
    this.town = false,
  });

  final FamilyRepository family;
  final GrownUpRepository repo;
  final ReportEmailRepository email;
  final ChildSettingsRepository settings;

  /// The town is on (flag `build_loop`): one time each day, the town's, and
  /// only the settings the town obeys.
  final bool town;

  Future<_SettingsData> _load() async {
    List<Child> kids;
    try {
      kids = await family.children();
      await settings.rememberChildren([
        for (final c in kids) (id: c.id, name: c.name),
      ]);
    } on ApiException catch (e) {
      // offline: the children this phone last showed, with their kept
      // settings (a change then says it can't be saved)
      final kept = e.offline ? await settings.cachedChildren() : const [];
      if (kept.isEmpty) rethrow;
      kids = [for (final k in kept) Child(id: k.id, name: k.name)];
    }
    // read together: offline, each can wait for the whole timeout
    final out = await Future.wait([for (final c in kids) _settingsOf(c)]);
    return (children: out, prefs: await repo.loadPrefs());
  }

  /// [c]'s settings: the list of children carries them; an older server:
  /// ask, else what this phone kept.
  Future<(Child, ChildSettings?)> _settingsOf(Child c) async {
    final carried = c.settings;
    if (carried != null) {
      await settings.remember(carried);
      return (c, carried);
    }
    try {
      return (c, await settings.load(c.id));
    } on ApiException {
      return (c, await settings.cached(c.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Loaded<_SettingsData>(
      load: _load,
      fallback: Paths.grownUps,
      builder: (context, data, _) {
        return AuraPage(
          top: const AuraTopBar(fallback: Paths.grownUps),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuraHeading(title: l.guSettingsTitle),
              for (final (child, s) in data.children) ...[
                PartLabel(child.name, top: 8),
                s == null
                    ? GuCard(child: Text(l.guSetCantRead))
                    : ChildSettingsCard(
                        key: ValueKey('settings-${child.id}'),
                        initial: s,
                        repo: settings,
                        town: town,
                      ),
              ],
              PartLabel(l.guSetThisPhone),
              _PadCard(initial: data.prefs, save: repo.savePrefs, town: town),
              const SizedBox(height: 12),
              ReportEmailCard(email: email),
              const SizedBox(height: 12),
              // PAR-13: reachable without leaving the app
              NavRow(
                icon: Icons.flag_outlined,
                label: l.reportProblemRow,
                detail: l.reportProblemRowDetail,
                onTap: () => context.push(Paths.reportProblem),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// One child's time each day (a picker) and read-aloud (a switch), each
/// saved on the server at once (PAR-05). A change that can't be saved goes
/// back and says why.
class ChildSettingsCard extends StatefulWidget {
  const ChildSettingsCard({
    super.key,
    required this.initial,
    required this.repo,
    this.town = false,
  });

  final ChildSettings initial;
  final ChildSettingsRepository repo;

  /// The town is on (flag `build_loop`): the one time each day is its.
  final bool town;

  @override
  State<ChildSettingsCard> createState() => _ChildSettingsCardState();
}

class _ChildSettingsCardState extends State<ChildSettingsCard> {
  late ChildSettings _s = widget.initial;
  bool _saving = false;

  /// What "No limit" is in the picker: the sheet pops an int.
  static const _noLimit = 0;

  Future<void> _save(
    ChildSettings shown,
    Future<ChildSettings> Function() send,
  ) async {
    final before = _s;
    setState(() {
      _s = shown;
      _saving = true;
    });
    final l = AppLocalizations.of(context)!;
    try {
      final saved = await send();
      if (!mounted) return;
      setState(() => _s = saved);
      // the sound follows the child's read-aloud when their lesson starts,
      // not the child edited last. Read aloud asked for but not on: the
      // server's read-aloud is off for now, so not Saved
      if (shown.readAloud && !saved.readAloud) {
        AuraToast.show(
          context,
          l.guSetReadAloudOff,
          icon: Icons.info_outline_rounded,
        );
      } else {
        AuraToast.show(context, l.guSaved);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _s = before);
      // not saved: never the Saved tick
      AuraToast.show(
        context,
        e.offline ? l.guSetOffline : l.guSetNotSaved,
        icon: Icons.error_outline_rounded,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  ChildSettings _with({
    int? minutes,
    bool setMinutes = false,
    bool? read,
    int? town,
    bool setTown = false,
  }) => ChildSettings(
    childId: _s.childId,
    dailyLimitMinutes: setMinutes ? minutes : _s.dailyLimitMinutes,
    dailyLimitIsDefault: setMinutes ? false : _s.dailyLimitIsDefault,
    readAloud: read ?? _s.readAloud,
    readAloudIsDefault: read != null ? false : _s.readAloudIsDefault,
    townMinutes: setTown ? town : _s.townMinutes,
    townMinutesIsDefault: setTown ? false : _s.townMinutesIsDefault,
  );

  /// With the town on: one time each day, whatever the child does in the
  /// app. Both lengths the server keeps are set to it, so neither can cut
  /// the day short behind the other.
  Future<void> _pickPlayMinutes() async {
    final l = AppLocalizations.of(context)!;
    final now = _s.playMinutes ?? _noLimit;
    final lengths = {
      ...ChildSettings.townMinuteChoices,
      if (now != _noLimit) now,
    }.toList()..sort();
    final picked = await showAuraSheet<int>(
      context,
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeading(title: l.guSetTime, body: l.guSetTownTimeSheetBody),
          for (final m in [...lengths, _noLimit]) ...[
            ChoiceTile(
              label: m == _noLimit ? l.guSetNoLimit : l.guSetMinutesLong(m),
              selected: m == now,
              onTap: () => Navigator.of(context).pop(m),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
    if (picked == null || !mounted || picked == now) return;
    final minutes = picked == _noLimit ? null : picked;
    await _save(
      _with(minutes: minutes, setMinutes: true, town: minutes, setTown: true),
      () => widget.repo.save(
        _s.childId,
        dailyLimitMinutes: minutes,
        townMinutes: minutes,
      ),
    );
  }

  /// The prototype's `pick`: a sheet of the lengths, and no limit.
  Future<void> _pickMinutes() async {
    final l = AppLocalizations.of(context)!;
    final now = _s.dailyLimitMinutes ?? _noLimit;
    final picked = await showAuraSheet<int>(
      context,
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetHeading(title: l.guSetTime, body: l.guSetTimeSheetBody),
          for (final m in [...ChildSettings.minuteChoices, _noLimit]) ...[
            ChoiceTile(
              label: m == _noLimit ? l.guSetNoLimit : l.guSetMinutesLong(m),
              selected: m == now,
              onTap: () => Navigator.of(context).pop(m),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
    if (picked == null || !mounted || picked == now) return;
    final minutes = picked == _noLimit ? null : picked;
    await _save(
      _with(minutes: minutes, setMinutes: true),
      () => widget.repo.save(_s.childId, dailyLimitMinutes: minutes),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final minutes = widget.town ? _s.playMinutes : _s.dailyLimitMinutes;
    return GuCard(
      child: Column(
        children: [
          KvRow(
            label: l.guSetTime,
            value: minutes == null ? l.guSetNoLimit : l.guSetMinutes(minutes),
            chevron: true,
            hint: l.guSetChangeHint,
            onTap: _saving
                ? null
                : widget.town
                ? _pickPlayMinutes
                : _pickMinutes,
          ),
          SwitchRow(
            label: l.guSetReadAloud,
            detail: widget.town
                ? l.guSetTownReadAloudDetail
                : l.guSetReadAloudDetail,
            value: _s.readAloud,
            divider: false,
            onChanged: _saving
                ? null
                : (v) => _save(
                    _with(read: v),
                    () => widget.repo.save(_s.childId, readAloud: v),
                  ),
          ),
        ],
      ),
    );
  }
}

/// This phone's lesson switches, each saved at once on the phone: the
/// bigger pad, patterns on the bars, and the left-handed tray.
class _PadCard extends StatefulWidget {
  const _PadCard({
    required this.initial,
    required this.save,
    required this.town,
  });

  final LessonPrefs initial;
  final Future<void> Function(LessonPrefs) save;

  /// With the town on there is no tray to mirror, so no left-handed
  /// switch; and the keys that grow are the town's answers.
  final bool town;

  @override
  State<_PadCard> createState() => _PadCardState();
}

class _PadCardState extends State<_PadCard> {
  late LessonPrefs _p = widget.initial;

  void _set(LessonPrefs p) {
    setState(() => _p = p);
    widget.save(_p);
    AuraToast.show(context, AppLocalizations.of(context)!.guSaved);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return GuCard(
      child: Column(
        children: [
          SwitchRow(
            label: widget.town ? l.guSetTownBigKeys : l.guSetBigPad,
            detail: widget.town
                ? l.guSetTownBigKeysDetail
                : l.guSetBigPadDetail,
            value: _p.biggerPad,
            onChanged: (v) => _set(_p.copyWith(biggerPad: v)),
          ),
          SwitchRow(
            label: l.guSetBarPatterns,
            detail: l.guSetBarPatternsDetail,
            value: _p.barPatterns,
            divider: !widget.town,
            onChanged: (v) => _set(_p.copyWith(barPatterns: v)),
          ),
          if (!widget.town)
            SwitchRow(
              label: l.guSetLeftHand,
              detail: l.guSetLeftHandDetail,
              value: _p.leftHand,
              divider: false,
              onChanged: (v) => _set(_p.copyWith(leftHand: v)),
            ),
        ],
      ),
    );
  }
}
