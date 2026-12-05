class AdminNotificationCampaign {
  const AdminNotificationCampaign({
    required this.id,
    required this.title,
    required this.body,
    required this.audience,
    required this.status,
    required this.totalRecipients,
    required this.sentCount,
    required this.failedCount,
    required this.channels,
    this.scheduledAt,
  });

  final int id;
  final String title;
  final String body;
  final String audience;
  final String status;
  final int totalRecipients;
  final int sentCount;
  final int failedCount;
  final List<String> channels;
  final DateTime? scheduledAt;
}