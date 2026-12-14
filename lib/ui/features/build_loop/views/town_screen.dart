import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../../../../data/services/sound_effects.dart';
import '../../../core/parts/aura_button.dart';
import '../../../core/theme/tokens.dart';
import '../../child_home/views/play_icon_button.dart';
import '../build_loop_content.dart';
import '../build_loop_controller.dart';
import '../town/town_game.dart';

// DEV SLICE (flag `build_loop`) — the town: a Flame isometric world (pan +
// pinch-zoom) with a Flutter HUD on top (avatar, seeds, sound, town name +
// progress), a fox mayor intro, and the "Today's jobs" sheet. Tapping a
// plot or a job opens the existing solve flow; a solved job builds its
// building on the plot. All art is placeholder (town/town_sprites.dart).
class TownScreen extends StatefulWidget {
  const TownScreen({
    super.key,
    required this.controller,
    required this.onPlay,
    required this.onHome,
  });

  final BuildLoopController controller;
  final ValueChanged<BuildJob> onPlay;
  final VoidCallback onHome;

  @override
  State<TownScreen> createState() => _TownScreenState();
}

class _TownScreenState extends State<TownScreen> {
  late final TownGame _game;
  int _foxLine = 0;

  static const _foxLines = [
    'Welcome to Maple Hill, Mayor!',
    'Tap a plot — solve its puzzle to build it.',
  ];

  // each job's plot, placed along the village path network (see TownGame)
  static const _plots = [
    (jobId: 'wall', col: 2, row: 2),
    (jobId: 'plank', col: 4, row: 3),
    (jobId: 'order', col: 3, row: 5),
  ];

  @override
  void initState() {
    super.initState();
    _game = TownGame(
      plots: _plots,
      isBuilt: widget.controller.isBuilt,
      onTapPlot: (id) => widget.onPlay(jobById(id)),
    );
    widget.controller.addListener(_onBuilt);
  }

  void _onBuilt() => _game.refreshPlots();

  @override
  void dispose() {
    widget.controller.removeListener(_onBuilt);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: GameWidget(game: _game)),
          SafeArea(
            child: Column(
              children: [
                _Hud(controller: widget.controller, onHome: widget.onHome),
                const Spacer(),
                if (_foxLine < _foxLines.length)
                  _FoxBubble(
                    line: _foxLines[_foxLine],
                    onTap: () => setState(() => _foxLine++),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: AuraButton(
                    key: const Key('todaysJobs'),
                    label: "Today's jobs",
                    leading: const Icon(Icons.construction_rounded, size: 24),
                    onPressed: () => _openJobs(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openJobs(BuildContext context) async {
    final job = await showModalBottomSheet<BuildJob>(
      context: context,
      backgroundColor: AuraColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text("Today's jobs", style: AuraText.sheetTitle),
                const SizedBox(height: 14),
                for (final job in buildJobs) ...[
                  AuraButton(
                    key: Key('job-${job.id}'),
                    label: widget.controller.isBuilt(job.id)
                        ? '${job.title}  ✓'
                        : job.title,
                    color: widget.controller.isBuilt(job.id)
                        ? AuraButtonColor.blue
                        : AuraButtonColor.white,
                    leading: Icon(
                      widget.controller.isBuilt(job.id)
                          ? Icons.check_circle_rounded
                          : Icons.handyman_rounded,
                      size: 24,
                    ),
                    onPressed: () => Navigator.of(context).pop(job),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    if (job != null) widget.onPlay(job);
  }
}

/// The top HUD: avatar, town name + progress, seeds chip, sound toggle,
/// and the way home.
class _Hud extends StatelessWidget {
  const _Hud({required this.controller, required this.onHome});

  final BuildLoopController controller;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Row(
        children: [
          PlayIconButton(
            icon: Icons.home_rounded,
            tooltip: 'Home',
            onPressed: onHome,
          ),
          const SizedBox(width: 8),
          const CircleAvatar(
            backgroundColor: AuraColors.white,
            child: Text('🦊', style: TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Maple Hill', style: AuraText.kidName),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: controller.jobCount == 0
                        ? 0
                        : controller.builtCount / controller.jobCount,
                    minHeight: 8,
                    backgroundColor: AuraColors.white,
                    color: AuraColors.blue,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          _SeedsChip(count: controller.builtCount * 10),
          const _SoundToggle(),
        ],
      ),
    ),
  );
}

class _SeedsChip extends StatelessWidget {
  const _SeedsChip({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: AuraColors.white,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text('🌱 $count', style: AuraText.kidName.copyWith(fontSize: 16)),
  );
}

class _SoundToggle extends StatelessWidget {
  const _SoundToggle();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: AuraSound.soundOn,
    builder: (context, on, _) => PlayIconButton(
      icon: on ? Icons.volume_up_rounded : Icons.volume_off_rounded,
      tooltip: on ? 'Sound on' : 'Sound off',
      onPressed: () => AuraSound.soundOn.value = !on,
    ),
  );
}

/// The fox mayor's intro bubble; tap to continue.
class _FoxBubble extends StatelessWidget {
  const _FoxBubble({required this.line, required this.onTap});

  final String line;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    child: GestureDetector(
      key: const Key('foxBubble'),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AuraColors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(color: AuraColors.barShade, blurRadius: 8, offset: Offset(0, 3)),
          ],
        ),
        child: Row(
          children: [
            const Text('🦊', style: TextStyle(fontSize: 28)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(line, style: AuraText.play.copyWith(fontSize: 16)),
            ),
            const Icon(Icons.touch_app_rounded, color: AuraColors.blue),
          ],
        ),
      ),
    ),
  );
}
