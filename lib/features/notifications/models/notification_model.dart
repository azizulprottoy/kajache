/// One in-app notification (GET /notification/me).
///
/// Named AppNotification so it doesn't clash with Flutter's own
/// `Notification` class.
class AppNotification {
  final String id;
  final String title;
  final String message;
  final bool isRead;
  final DateTime? createdAt;

  /// What it is about, e.g. {type: 'booking', bookingId: '…'}: the same
  /// payload a push carries, used to open the right screen on tap.
  final Map<String, dynamic> data;

  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
    required this.data,
  });

  /// `data.type`, or '' for plain messages (e.g. staff announcements).
  String get type => data['type']?.toString() ?? '';

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    return AppNotification(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      message: (json['message'] ?? '').toString(),
      isRead: json['isRead'] == true,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '')?.toLocal(),
      data: data is Map ? Map<String, dynamic>.from(data) : const {},
    );
  }

  AppNotification copyWith({bool? isRead}) => AppNotification(
        id: id,
        title: title,
        message: message,
        isRead: isRead ?? this.isRead,
        createdAt: createdAt,
        data: data,
      );
}
