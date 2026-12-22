class ApiConstants {
  // Use local backend during development and testing.
  // For emulator: use 10.0.2.2. For a physical Android device, replace this with your PC's local IP.
  static const bool useLocalBackend = false;
  static const String localBaseUrl = 'http://10.0.2.2:5000';
  static const String localNetworkBaseUrl = 'http://192.168.0.109:5000';
  static const String prodBaseUrl = 'https://legalconnect-backend-bw57.onrender.com';
  static const String baseUrl =
      useLocalBackend ? localNetworkBaseUrl : prodBaseUrl;

  // Auth
  static const String register = '$baseUrl/api/auth/register';
  static const String verifyOtp = '$baseUrl/api/auth/verify-otp';
  static const String resendOtp = '$baseUrl/api/auth/resend-otp';
  static const String forgotPassword = '$baseUrl/api/auth/forgot-password';
  static const String resetPassword = '$baseUrl/api/auth/reset-password';
  static const String login = '$baseUrl/api/auth/login';

  // Client
  static const String clientProfile = '$baseUrl/api/clients/profile';
  static const String clientDashboard = '$baseUrl/api/client/dashboard';
  static const String searchAdvocates = '$baseUrl/api/client/search';

  // Advocate
  static const String advocateProfile = '$baseUrl/api/advocates/profile';
  static const String getAllAdvocates = '$baseUrl/api/advocates';

  // Achievements
  static const String achievements = '$baseUrl/api/achievements';

  // Chat
  static const String chatMessage = '$baseUrl/api/chat/message';
  static const String chatTopics = '$baseUrl/api/chat/topics';
  static const String news = '$baseUrl/api/news';

  // Upload
  static const String uploadImage = '$baseUrl/api/upload/profile-image';

  // Messages
  static const String sendMessage = '$baseUrl/api/messages/send';
  static const String inbox = '$baseUrl/api/messages/inbox';
  static const String unreadCount = '$baseUrl/api/messages/unread';
  static const String calendarEvents = '$baseUrl/api/calendar';
  static String calendarEvent(int id) => '$calendarEvents/$id';
  static String conversation(int userId) =>
      '$baseUrl/api/messages/conversation/$userId';
  static String deleteConversation(int userId) =>
      '$baseUrl/api/messages/conversation/$userId';
  static String deleteMessage(int messageId) =>
      '$baseUrl/api/messages/message/$messageId';
}
