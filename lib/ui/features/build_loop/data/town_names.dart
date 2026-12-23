// The names a child can give their town (the v5 demo's signs), in US
// English. A picked name is kept and sent as its id only, so the town
// document still holds no free text (PRV-01). A name the child types is
// kept on this phone only, and never sent.

typedef TownName = ({String id, String name, String pic});

const townNames = <TownName>[
  (id: 'T00', name: 'Sunny Meadow', pic: '☀️🌼'),
  (id: 'T01', name: 'Maple Hill', pic: '🍁⛰️'),
  (id: 'T02', name: 'Pebble Brook', pic: '🪨💧'),
  (id: 'T03', name: 'Clover Field', pic: '🍀🌾'),
  (id: 'T04', name: 'Honey Vale', pic: '🍯🐝'),
  (id: 'T05', name: 'Willow Bend', pic: '🌳🌊'),
  (id: 'T06', name: 'Apple Grove', pic: '🍎🌳'),
  (id: 'T07', name: 'Berry Bay', pic: '🫐🌊'),
  (id: 'T08', name: 'Acorn Hollow', pic: '🌰🌳'),
  (id: 'T09', name: 'Daisy Downs', pic: '🌼🌼'),
  (id: 'T10', name: 'Misty Pond', pic: '🌫️💧'),
  (id: 'T11', name: 'Sunflower Glen', pic: '🌻🌻'),
  (id: 'T12', name: 'Puddle Lane', pic: '💧🌧️'),
  (id: 'T13', name: 'Rainbow Ridge', pic: '🌈⛰️'),
  (id: 'T14', name: 'Cozy Corner', pic: '🏡🧣'),
  (id: 'T15', name: 'Bramble Farm', pic: '🫐🚜'),
  (id: 'T16', name: 'Lily Lake', pic: '🌸💧'),
  (id: 'T17', name: 'Pumpkin Patch', pic: '🎃🌱'),
  (id: 'T18', name: 'Cherry Creek', pic: '🍒💧'),
  (id: 'T19', name: 'Moonbeam Valley', pic: '🌙⛰️'),
  (id: 'T20', name: 'Teapot Town', pic: '🫖🏡'),
  (id: 'T21', name: 'Buttercup Hill', pic: '🌼⛰️'),
  (id: 'T22', name: 'Fern Gully', pic: '🌿🌿'),
  (id: 'T23', name: 'Breezy Point', pic: '🍃🌊'),
  (id: 'T24', name: 'Sunny Hollow', pic: '☀️🌳'),
  (id: 'T25', name: 'Pebble Creek', pic: '🪨💧'),
  (id: 'T26', name: 'Honeybee Hill', pic: '🐝⛰️'),
  (id: 'T27', name: 'Puddle Bay', pic: '💧⛵'),
  (id: 'T28', name: 'Jellybean Jetty', pic: '🍬⛵'),
  (id: 'T29', name: 'Pancake Park', pic: '🥞🌳'),
];

/// For older mayors (the demo's age 9 and up; here the oldest band).
const olderTownNames = <TownName>[
  (id: 'T30', name: 'Iron Ridge', pic: '⛏️⛰️'),
  (id: 'T31', name: 'Falcon Bay', pic: '🦅🌊'),
  (id: 'T32', name: 'Granite Peak', pic: '🪨🏔️'),
  (id: 'T33', name: 'Thunder Creek', pic: '⚡💧'),
  (id: 'T34', name: 'Silver Pines', pic: '🌲✨'),
  (id: 'T35', name: 'Comet Harbor', pic: '☄️⚓'),
];

/// The id kept when the child typed their own name.
const ownTownId = 'own';

/// The town's name before one is chosen, and for a town from before names.
const defaultTownName = 'Sunny Meadow';

String? townNameOf(String? id) {
  for (final t in [...townNames, ...olderTownNames]) {
    if (t.id == id) return t.name;
  }
  return null;
}

/// Letters and single spaces, each word with a capital: "pebble  rock" →
/// "Pebble Rock".
String tidyTownName(String raw) => raw
    .replaceAll(RegExp(r'[^A-Za-z ]'), '')
    .split(' ')
    .where((w) => w.isNotEmpty)
    .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
    .join(' ');

// Words a town may not be called. Short on purpose: the name stays on this
// phone and is seen only by the child, so this catches the obvious.
const _notForATown = {
  'poo', 'poop', 'butt', 'fart', 'stupid', 'dumb', 'idiot', 'hate', //
  'kill', 'dead', 'die', 'sex', 'damn', 'hell', 'crap', 'shit', 'fuck',
  'ass', 'piss', 'bitch', 'dick',
};

/// Null when [name] is a fine town name; otherwise what to say.
String? townNameProblem(String name) {
  final letters = name.replaceAll(' ', '');
  if (letters.length < 3) return 'Type a name with at least 3 letters first.';
  if (name.length > 18) return 'That name is too long. Try a shorter one.';
  final words = name.toLowerCase().split(' ');
  if (words.any(_notForATown.contains)) {
    return 'Let’s pick a kinder name for your town.';
  }
  return null;
}
