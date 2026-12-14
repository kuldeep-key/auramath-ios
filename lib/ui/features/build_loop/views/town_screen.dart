import 'package:flutter/material.dart';

import '../../../core/parts/aura_button.dart';
import '../../../core/parts/aura_page.dart';
import '../../child_home/views/play_icon_button.dart';
import '../../../core/parts/ribbon.dart';
import '../../../core/theme/tokens.dart';
import '../build_loop_content.dart';
import '../build_loop_controller.dart';

// DEV SLICE (flag `build_loop`) — the town: a plain Flutter scene (Flame is
// a later polish) with a "Today's jobs" sheet. Each job is a bar-model
// problem; built jobs show a tick and their piece on the skyline.
class TownScreen extends StatelessWidget {
  const TownScreen({
    super.key,
    required this.controller,
    required this.onPlay,
    required this.onHome,
  });

  final BuildLoopController controller;

  /// Open a job to play it.
  final ValueChanged<BuildJob> onPlay;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => AuraPage(
        play: true,
        say: 'Welcome to the build site. Pick a job!',
        top: Align(
          alignment: Alignment.centerLeft,
          child: PlayIconButton(
            icon: Icons.home_rounded,
            tooltip: 'Home',
            onPressed: onHome,
          ),
        ),
        body: _Skyline(controller: controller),
        bottom: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Ribbon(
              text: controller.allBuilt
                  ? 'Every job is built. Great work!'
                  : '${controller.builtCount} of ${controller.jobCount} built',
            ),
            const SizedBox(height: 12),
            AuraButton(
              key: const Key('todaysJobs'),
              label: "Today's jobs",
              leading: const Icon(Icons.construction_rounded, size: 24),
              onPressed: () => _openJobs(context),
            ),
          ],
        ),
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
      builder: (context) => SafeArea(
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
                  label: controller.isBuilt(job.id)
                      ? '${job.title}  ✓'
                      : job.title,
                  color: controller.isBuilt(job.id)
                      ? AuraButtonColor.blue
                      : AuraButtonColor.white,
                  leading: Icon(
                    controller.isBuilt(job.id)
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
    );
    if (job != null) onPlay(job);
  }
}

/// A simple skyline: a house per job, built ones lit, with their piece
/// resting on the ground. Plain Flutter stand-in for the Flame town.
class _Skyline extends StatelessWidget {
  const _Skyline({required this.controller});

  final BuildLoopController controller;

  @override
  Widget build(BuildContext context) => Center(
    child: Wrap(
      spacing: 18,
      runSpacing: 18,
      alignment: WrapAlignment.center,
      children: [
        for (final job in buildJobs)
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                controller.isBuilt(job.id) ? '🏠' : '🚧',
                style: const TextStyle(fontSize: 64),
              ),
              const SizedBox(height: 4),
              Text(
                job.title,
                style: AuraText.play.copyWith(
                  fontSize: 14,
                  color: AuraColors.white,
                ),
              ),
            ],
          ),
      ],
    ),
  );
}
