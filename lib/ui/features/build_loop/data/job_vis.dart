// QST-10 / QST-31: the picture a job question shows, as the farm valley
// demo describes it (`vis:{k:..., ...}`). Every number in it comes from the
// question's own numbers, so the picture and the answer check agree.

class JobVis {
  const JobVis(this.k, [this.v = const {}]);

  /// The picture kind: bond, frame, objects, pv, seq, column, bars, word,
  /// chain, array, share, queue, towers, planks, compare.
  final String k;

  /// Its fields, named as in the demo (e.g. frame: a, b, total).
  final Map<String, Object?> v;

  int? n(String key) => (v[key] as num?)?.toInt();
  String? s(String key) => v[key] as String?;
  List<Object?>? l(String key) => v[key] as List<Object?>?;
}
