class NotificationModel {
  final String id;
  final String title;
  final String message;
  final String category;
  final bool isRead;
  final String createdAt;

  const NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    this.isRead = false,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'message': message,
        'category': category,
        'is_read': isRead ? 1 : 0,
        'created_at': createdAt,
      };

  factory NotificationModel.fromMap(Map<String, dynamic> map) => NotificationModel(
        id: map['id'] as String,
        title: map['title'] as String,
        message: map['message'] as String,
        category: map['category'] as String,
        isRead: ((map['is_read'] as num?) ?? 0).toInt() == 1,
        createdAt: map['created_at'] as String,
      );
}

