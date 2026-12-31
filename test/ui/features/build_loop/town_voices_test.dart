import 'package:auramath/data/services/voice.dart';
import 'package:auramath/ui/features/build_loop/data/town_jobs.dart';
import 'package:auramath/ui/features/build_loop/flow/town_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// Julia, 31 Dec: Grandpa Bramble, Ollie the otter and Nana Rosa each speak
/// in their own voice; everyone else's lines are Bramble's.
void main() {
  test('each job is said in its asker’s voice, or Bramble’s', () {
    expect(townVoiceOf('Ollie'), 'ollie');
    expect(townVoiceOf('Nana Rosa'), 'rosa');
    for (final who in ['Grandpa Bramble', 'Maria', 'Benny', null]) {
      expect(townVoiceOf(who), brambleVoiceId, reason: '$who');
    }
    // the jobs name them as the voices expect
    final askers = {for (final j in townJobs) j.who};
    expect(askers, containsAll(['Ollie', 'Nana Rosa']));
  });

  test('a line with a voice goes to that voice; one without is Bramble’s', () {
    final plain = <String>[];
    final as = <(String, String)>[];
    final ui = TownUi()
      ..speaker = plain.add
      ..speakerAs = (t, v) => as.add((t, v));
    ui.say('Can you help me sort the post?', voice: 'ollie');
    ui.say('Nice road!');
    expect(as, [('Can you help me sort the post?', 'ollie')]);
    expect(plain, ['Nice road!']);
    // a voice that can't read as a character: the plain speaker reads it
    final ui2 = TownUi()..speaker = plain.add;
    ui2.say('Hooray!', voice: 'rosa');
    expect(plain.last, 'Hooray!');
  });
}
