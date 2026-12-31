enum DashboardRole { admin, communityMember }

class DashboardActivity {
  const DashboardActivity({
    required this.surveyTitle,
    required this.occurredAt,
    this.memberName,
  });

  final String surveyTitle;
  final DateTime? occurredAt;
  final String? memberName;

  factory DashboardActivity.fromJson(Map<String, dynamic> json) =>
      DashboardActivity(
        surveyTitle: json['survey_title'] as String? ?? 'Survey activity',
        memberName: json['member_name'] as String?,
        occurredAt: DateTime.tryParse(json['occurred_at'] as String? ?? ''),
      );
}

class DashboardSummary {
  const DashboardSummary({
    required this.role,
    required this.stats,
    required this.recentActivity,
  });

  final DashboardRole role;
  final Map<String, int> stats;
  final List<DashboardActivity> recentActivity;

  bool get isAdmin => role == DashboardRole.admin;

  factory DashboardSummary.fromJson(Object? value) {
    if (value is! Map) throw const FormatException('Invalid dashboard summary');
    final json = Map<String, dynamic>.from(value);
    final role = switch (json['role']) {
      'admin' => DashboardRole.admin,
      'community_member' => DashboardRole.communityMember,
      _ => throw const FormatException('Unknown account role'),
    };
    final rawStats = json['stats'];
    if (rawStats is! Map) {
      throw const FormatException('Invalid dashboard stats');
    }
    final stats = Map<String, int>.fromEntries(
      rawStats.entries.map(
        (entry) => MapEntry(
          entry.key as String,
          entry.value is num ? (entry.value as num).toInt() : 0,
        ),
      ),
    );
    final rawActivity = json['recent_activity'];
    if (rawActivity is! List) {
      throw const FormatException('Invalid dashboard activity');
    }
    return DashboardSummary(
      role: role,
      stats: stats,
      recentActivity: rawActivity
          .whereType<Map>()
          .map(
            (activity) =>
                DashboardActivity.fromJson(Map<String, dynamic>.from(activity)),
          )
          .toList(growable: false),
    );
  }
}
