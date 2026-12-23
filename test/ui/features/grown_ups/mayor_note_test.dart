import 'package:auramath/data/repositories/town_repository.dart';
import 'package:auramath/ui/features/build_loop/data/mayor_note.dart';
import 'package:auramath/ui/features/build_loop/data/town_content.dart';
import 'package:auramath/ui/features/grown_ups/views/mayor_note_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import '../../../helpers/shots.dart';
import 'gu_fakes.dart';

/// The Mayor's Note (AUR-224): the week in words, behind the passcode.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TownContent content;
  setUpAll(() async => content = await TownContent.load());
  final now = DateTime(2026, 12, 22, 18);
  String day(int back) => DateFormat(
    'yyyy-MM-dd',
  ).format(DateTime(now.year, now.month, now.day - back));

  Map<String, Object?> state() => {
    'town': 'T01',
    'visits': [day(20), day(3), day(1), day(0)],
    'builds': [
      {'id': 'B01', 'at': DateTime(2026, 12, 1).millisecondsSinceEpoch},
      {'id': 'B02', 'at': DateTime(2026, 12, 20).millisecondsSinceEpoch},
    ],
    'skills': [
      {
        'id': 'add',
        'band': 'B',
        'recent': [
          for (var i = 0; i < 4; i++) {'clean': i != 1, 'day': day(1)},
        ],
        'taught': 0,
        'ease': false,
      },
      {
        'id': 'take',
        'band': 'B',
        'recent': [
          {'clean': false, 'day': day(0)},
        ],
        'taught': 1,
        'ease': true,
      },
      {'id': 'compare', 'band': 'B', 'recent': [], 'taught': 0},
    ],
    'log': [
      {'id': 'p1', 'outcome': 'fixed'},
    ],
  };

  test('in words: days this week, each kind’s status, what is new, effort', () {
    final n = MayorNote.of(
      state(),
      name: 'Milo',
      town: 'Honey Vale',
      now: now,
    )!;
    expect(n.days, 3);
    expect(n.skills, [
      (kind: 'Adding', status: 'Getting steadier'),
      (kind: 'Taking away', status: 'Still tricky'),
      (kind: 'Comparing', status: 'Just started'),
    ]);
    expect(n.builtThisWeek, ['B02']);
    expect(n.effort, contains('fixed it on their own'));
    expect(n.ask, contains('Honey Vale'));
  });

  test('a child who has not been to town has no note', () {
    expect(MayorNote.of(null, name: 'Milo', town: 'x', now: now), isNull);
  });

  testWidgets('the screen: no speed, no comparison, no totals', (tester) async {
    final g = await Gu.make(tester);
    g.server.on('GET /api/children/child-1/town', {'state': state()});
    await tester.pumpWidget(
      shotApp(
        MayorNoteScreen(
          childId: 'child-1',
          family: g.deps.family,
          town: TownRepository(g.deps.client, g.store),
          now: () => now,
          content: () async => content,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mayor’s Note'), findsOneWidget);
    expect(find.textContaining('played in town on 3 days'), findsOneWidget);
    expect(find.text('Getting steadier'), findsOneWidget);
    expect(find.textContaining('the family cottage'), findsOneWidget);
    expect(find.text(MayorNote.footer), findsOneWidget);
    expect(
      find.textContaining(RegExp(r'\d+ of \d+|faster|slower|than other')),
      findsNothing,
    );
  });

  testWidgets('QST-23: the curriculum codes, folded, only with the flag', (
    tester,
  ) async {
    Future<void> pump(bool codes) async {
      final g = await Gu.make(tester);
      g.server.on('GET /api/children/child-1/town', {'state': state()});
      await tester.pumpWidget(
        shotApp(
          MayorNoteScreen(
            childId: 'child-1',
            family: g.deps.family,
            town: TownRepository(g.deps.client, g.store),
            now: () => now,
            content: () async => content,
            curriculumCodes: codes,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await pump(false);
    expect(find.text('Getting steadier'), findsOneWidget);
    expect(find.text('Curriculum codes'), findsNothing);

    await pump(true);
    await tester.ensureVisible(find.text('Curriculum codes'));
    await tester.tap(find.text('Curriculum codes'));
    await tester.pumpAndSettle();
    expect(find.textContaining('AC9M1N08'), findsNWidgets(3));
    expect(find.text(curriculumNote), findsOneWidget);
  });
}
