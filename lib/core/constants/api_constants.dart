/// Backend API endpoints and storage key constants.
class ApiConstants {
  ApiConstants._();

  /// Production API base URL, configurable at build time via `--dart-define=API_BASE_URL=...`.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://ai-powered-crm-uhrh.onrender.com',
  );

  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);

  // Auth endpoints
  static const String login = '/api/auth/login/';
  static const String refresh = '/api/auth/refresh/';
  static const String me = '/api/auth/me/';
  static const String logout = '/api/auth/logout/';

  // Leads & pipeline endpoints
  static const String leads = '/api/leads/';
  static String leadById(int id) => '/api/leads/$id/';
  static const String leadStages = '/api/lead-stages/';
  static const String leadSources = '/api/leads/sources/';
  static String leadComments(int id) => '/api/leads/$id/comments/';
  static String leadNotes(int id) => '/api/leads/$id/notes/';
  static String leadStageTasks(int id) => '/api/leads/$id/stage-tasks/';
  static String toggleStageTask(int taskId) =>
      '/api/leads/stage-tasks/$taskId/toggle-complete/';
  static String assignLead(int id) => '/api/leads/$id/assign/';
  static const String users = '/api/users/';

  // ICP endpoints
  static String leadIcp(int id) => '/api/leads/$id/icp/';
  static String leadIcpQualify(int id) => '/api/leads/$id/icp/qualify/';
  static String leadIcpHistory(int id) => '/api/leads/$id/icp/history/';

  // Follow-ups endpoints
  static const String followUps = '/api/follow-ups/';
  static const String followUpsToday = '/api/follow-ups/today/';
  static const String followUpsOverdue = '/api/follow-ups/overdue/';
  static String followUpById(int id) => '/api/follow-ups/$id/';
  static String followUpComplete(int id) => '/api/follow-ups/$id/complete/';

  // Targets endpoints
  static const String targetsCurrent = '/api/targets/current/';
  static const String targets = '/api/targets/';

  // Notifications endpoints
  static const String notifications = '/api/notifications/';
  static const String notificationsUnreadCount = '/api/notifications/unread-count/';
  static String notificationRead(int id) => '/api/notifications/$id/read/';
  static const String notificationsMarkAllRead = '/api/notifications/mark-all-read/';
  static String notificationById(int id) => '/api/notifications/$id/';
}

class StorageKeys {
  StorageKeys._();

  static const String accessToken = 'crm_access_token';
  static const String refreshToken = 'crm_refresh_token';
  static const String userData = 'crm_user_data';
  static const String biometricsEnabled = 'crm_biometrics_enabled';
}
