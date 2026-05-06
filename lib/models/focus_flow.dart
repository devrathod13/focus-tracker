class FocusFlow {
  final String id;
  final String name;
  final int durationMinutes;
  final int allowedPauseSeconds;
  final List<String> restrictedApps;
  final String creatorEmail;
  final String supervisorPhone;

  FocusFlow({
    required this.id,
    required this.name,
    required this.durationMinutes,
    required this.allowedPauseSeconds,
    required this.restrictedApps,
    required this.creatorEmail,
    required this.supervisorPhone,
  });

  String get shareLink => 'focus://flow/$id';
}
