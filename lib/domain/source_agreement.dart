/// Cross-checking of the values several sources report about one item.
///
/// A single source can be wrong or can be unavailable. When two independent
/// sources report the same value, the value is much harder to get wrong, so
/// the application only shows an item once the sources agree on it.
///
/// The rule is deliberately strict: an item that only one source reports is
/// not shown at all. A disagreement is resolved in favour of the source that
/// the caller marks as authoritative, and the disagreement is reported so
/// the user is never shown a silently patched value.
library;

/// What the sources say about one item.
enum SourceAgreement {
  /// Every source that reported the item reported the same value.
  ///
  /// The value is shown as verified.
  agreed,

  /// The sources reported different values.
  ///
  /// The authoritative value is shown and the item is marked as disputed.
  disputed,

  /// Only one source reported the item.
  ///
  /// The item is not shown. A single source is not enough to publish.
  single,

  /// No source reported the item.
  missing,
}

/// The outcome of comparing the values of several sources.
class CrossChecked<T> {
  const CrossChecked({
    required this.agreement,
    required this.value,
    required this.reportedBy,
    required this.disputedBy,
  });

  /// Builds the outcome of the reports of [sources].
  ///
  /// [sources] maps the name of a source to the value it reported, or to
  /// null when the source does not know the item. [equal] decides whether
  /// two values agree; the default compares them with the equality operator.
  ///
  /// [authoritative] names the source whose value wins when the sources
  /// disagree. When it is absent, the value of the first source that
  /// reported the item is used.
  factory CrossChecked.of(
    Map<String, T?> sources, {
    required String? authoritative,
    bool Function(T a, T b)? equal,
  }) {
    final same = equal ?? (a, b) => a == b;
    final reported = <String, T>{};
    for (final entry in sources.entries) {
      final value = entry.value;
      if (value == null) continue;
      reported[entry.key] = value;
    }
    if (reported.isEmpty) {
      return CrossChecked<T>(
        agreement: SourceAgreement.missing,
        value: null,
        reportedBy: const [],
        disputedBy: const [],
      );
    }
    final entries = reported.entries.toList(growable: false);
    final names = entries.map((entry) => entry.key).toList(growable: false);
    if (entries.length == 1) {
      return CrossChecked<T>(
        agreement: SourceAgreement.single,
        value: entries.first.value,
        reportedBy: names,
        disputedBy: const [],
      );
    }
    final reference = entries.first.value;
    final disputed = <String>[
      for (final entry in entries.skip(1))
        if (!same(reference, entry.value)) entry.key,
    ];
    if (disputed.isEmpty) {
      return CrossChecked<T>(
        agreement: SourceAgreement.agreed,
        value: reference,
        reportedBy: names,
        disputedBy: const [],
      );
    }
    final T winner;
    final authoritativeEntry = authoritative == null
        ? null
        : entries.where((entry) => entry.key == authoritative).firstOrNull;
    if (authoritativeEntry != null) {
      winner = authoritativeEntry.value;
    } else {
      winner = reference;
    }
    return CrossChecked<T>(
      agreement: SourceAgreement.disputed,
      value: winner,
      reportedBy: names,
      disputedBy: disputed,
    );
  }

  /// How the sources agree about the item.
  final SourceAgreement agreement;

  /// The value the application shows, or null when nothing was reported.
  final T? value;

  /// The names of the sources that reported the item.
  final List<String> reportedBy;

  /// The names of the sources whose value differs from the shown one.
  final List<String> disputedBy;

  /// True when the value is confirmed by more than one source.
  bool get isVerified => agreement == SourceAgreement.agreed;

  /// True when the sources disagree.
  bool get isDisputed => agreement == SourceAgreement.disputed;

  /// True when only one source reported the item.
  bool get isSingleSourced => agreement == SourceAgreement.single;

  /// True when nothing was reported.
  bool get isMissing => agreement == SourceAgreement.missing;

  /// True when the item may be shown to the user.
  ///
  /// A single sourced item is never shown, because the application does not
  /// publish a value that no other source could confirm.
  bool get isPublishable =>
      agreement == SourceAgreement.agreed ||
      agreement == SourceAgreement.disputed;
}
