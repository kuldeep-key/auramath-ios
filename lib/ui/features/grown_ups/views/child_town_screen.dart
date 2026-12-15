import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/family_repository.dart';
import '../../../../data/repositories/town_repository.dart';
import '../../../../routing/paths.dart';
import '../../build_loop/game/gfx.dart' show TownColors;
import '../../build_loop/ui/town_screen.dart';

/// A child's town, for a grown-up to look at (dev slice, flag
/// `build_loop`): from the child's page in the Family area, behind the
/// passcode. The town is the one the child sees, as they left it; the
/// grown-up can look round and zoom, and tap a build for its name. They
/// cannot build, and nothing they do is saved, so the town stays the
/// child's own. What stands there is named, never counted or scored
/// (PAR-03).
class ChildTownScreen extends StatefulWidget {
  const ChildTownScreen({
    super.key,
    required this.childId,
    required this.family,
    required this.town,
  });

  final String childId;
  final FamilyRepository family;
  final TownRepository town;

  @override
  State<ChildTownScreen> createState() => _ChildTownScreenState();
}

class _ChildTownScreenState extends State<ChildTownScreen> {
  String? _name;

  @override
  void initState() {
    super.initState();
    _find();
  }

  Future<void> _find() async {
    Child? child;
    try {
      final children = await widget.family.children();
      child = children.where((c) => c.id == widget.childId).firstOrNull;
    } on Object {
      // not read: as a child who is not in this family
    }
    if (!mounted) return;
    if (child == null) {
      context.go(Paths.grownUps);
    } else {
      setState(() => _name = child!.name);
    }
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Paths.learning(widget.childId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = _name;
    // the same sky the town itself waits on, so one fades into the other
    if (name == null) return const ColoredBox(color: TownColors.water);
    return TownScreen(
      repository: widget.town,
      childId: widget.childId,
      visitOf: name,
      onHome: _back,
    );
  }
}
