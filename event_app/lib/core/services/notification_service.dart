/// Notification architecture prepared for future local/push alerts.
///
/// NOTE: Remote push notifications (FCM + Cloud Functions) are intentionally
/// not enabled by default because scheduled server-side alerts require Blaze
/// billing / additional platform setup. In-app budget & goal alerts work free
/// and offline right now via [evaluateAlerts].
enum AppNotificationKind {
  budgetApproaching,
  budgetExceeded,
  savingsGoalProgress,
  monthlySummary,
}

class AppNotificationItem {
  const AppNotificationItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
  });

  final String id;
  final AppNotificationKind kind;
  final String title;
  final String body;
  final DateTime createdAt;
}

abstract class NotificationService {
  Future<void> initialize();
  Future<void> scheduleLocalAlert(AppNotificationItem item);
  Future<void> cancelAll();
}

/// Free in-app stub implementation ready to be swapped with
/// `flutter_local_notifications` or Firebase Cloud Messaging later.
class InAppNotificationService implements NotificationService {
  final List<AppNotificationItem> _pending = [];

  List<AppNotificationItem> get pending => List.unmodifiable(_pending);

  @override
  Future<void> initialize() async {}

  @override
  Future<void> scheduleLocalAlert(AppNotificationItem item) async {
    _pending.removeWhere((e) => e.id == item.id);
    _pending.add(item);
  }

  @override
  Future<void> cancelAll() async {
    _pending.clear();
  }
}
