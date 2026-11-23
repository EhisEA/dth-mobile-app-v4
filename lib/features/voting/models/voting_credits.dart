class VotingCredits {
  const VotingCredits({
    required this.used,
    required this.total,
    required int remaining,
  }) : remaining = remaining < 0 ? 0 : remaining;

  final int used;
  final int total;

  /// Backend-provided `remaining_votes` (never negative). Falls back to
  /// `total - used` when the backend omits it.
  final int remaining;

  bool get hasCreditsRemaining => remaining > 0;

  String get label => "$remaining/$total votes";

  /// Header chip copy, e.g. `500 credits`.
  String get remainingLabel => "$remaining credits";

  VotingCredits copyWith({int? used, int? total, int? remaining}) {
    return VotingCredits(
      used: used ?? this.used,
      total: total ?? this.total,
      remaining: remaining ?? this.remaining,
    );
  }

  factory VotingCredits.fromUserVotingData(Map<String, dynamic> json) {
    final used = _asInt(json["casted_votes"]);
    final total = _asInt(json["total_votes_credit"]);
    final rawRemaining = json["remaining_votes"];
    return VotingCredits(
      used: used,
      total: total,
      remaining: rawRemaining == null
          ? (total - used).clamp(0, total < 0 ? 0 : total)
          : _asInt(rawRemaining),
    );
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? "") ?? 0;
  }
}
