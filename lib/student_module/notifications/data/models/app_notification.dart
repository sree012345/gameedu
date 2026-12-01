import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum NotificationType { assignment, event, classNotes, community, general }

extension NotificationTypeX on NotificationType {
  String get key => name;

  static NotificationType fromKey(String? value) {
    return NotificationType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => NotificationType.general,
    );
  }
}

/// Named AppNotification to avoid clashing with Flutter's `Notification` class.
class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    required this.isRead,
    required this.createdAt,
    this.data = const {},
  });

  final String id;
  final String userId;
  final String title;
  final String body;
  final NotificationType type;
  final bool isRead;
  final DateTime createdAt;

  /// Free payload for deep-linking (e.g. {'eventId': 'abc'}).
  final Map<String, dynamic> data;

  factory AppNotification.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final map = doc.data() ?? <String, dynamic>{};
    final ts = map['createdAt'];
    return AppNotification(
      id: doc.id,
      userId: (map['userId'] ?? '') as String,
      title: (map['title'] ?? '') as String,
      body: (map['body'] ?? '') as String,
      type: NotificationTypeX.fromKey(map['type'] as String?),
      isRead: (map['isRead'] ?? false) as bool,
      // serverTimestamp() is null for a moment on local writes
      createdAt: ts is Timestamp ? ts.toDate() : DateTime.now(),
      data: Map<String, dynamic>.from((map['data'] ?? {}) as Map),
    );
  }

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'title': title,
        'body': body,
        'type': type.key,
        'isRead': isRead,
        'createdAt': Timestamp.fromDate(createdAt),
        'data': data,
      };

  AppNotification copyWith({bool? isRead}) => AppNotification(
        id: id,
        userId: userId,
        title: title,
        body: body,
        type: type,
        isRead: isRead ?? this.isRead,
        createdAt: createdAt,
        data: data,
      );

  @override
  List<Object?> get props =>
      [id, userId, title, body, type, isRead, createdAt, data];
}
