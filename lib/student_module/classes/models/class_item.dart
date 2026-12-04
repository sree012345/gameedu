import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum ClassStatus { live, upcoming, ended }

class ClassItem extends Equatable {
  const ClassItem({
    required this.id,
    required this.title,
    required this.description,
    required this.mentorName,
    required this.topic,
    required this.audience,
    required this.college,
    required this.startsAt,
    required this.endsAt,
    required this.thumbnailKey,
    this.classCount,
  });

  final String id;
  final String title;
  final String description;
  final String mentorName;
  final String topic;
  final String audience;
  final String? college;
  final DateTime startsAt;
  final DateTime endsAt;
  final String thumbnailKey;

  /// Number of lessons in this course. Older records may omit this field.
  final int? classCount;

  static String _s(Object? value) => (value ?? '').toString().trim();

  static ClassItem? tryFromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    if (data == null) return null;

    final starts = data['startsAt'];
    final ends = data['endsAt'];
    if (starts is! Timestamp || ends is! Timestamp) return null;

    final audience = _s(data['audience']);
    final college = _s(data['college']);
    final count = data['classCount'];

    return ClassItem(
      id: doc.id,
      title: _s(data['title']),
      description: _s(data['description']),
      mentorName: _s(data['mentorName']),
      topic: _s(data['topic']),
      audience: audience.isEmpty ? 'general' : audience,
      college: college.isEmpty ? null : college,
      startsAt: starts.toDate(),
      endsAt: ends.toDate(),
      thumbnailKey: _s(data['thumbnailKey']),
      classCount: count is int && count >= 0 ? count : null,
    );
  }

  bool get isGeneral => audience.toLowerCase() == 'general';

  Duration get duration => endsAt.difference(startsAt);

  String get topicLabel => topicToLabel(topic);

  static String topicToLabel(String topic) {
    return topic
        .split('_')
        .where((word) => word.isNotEmpty)
        .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }

  ClassStatus statusAt(DateTime now) {
    if (now.isBefore(startsAt)) return ClassStatus.upcoming;
    if (now.isBefore(endsAt)) return ClassStatus.live;
    return ClassStatus.ended;
  }

  bool isVisibleTo(String userCollege) {
    if (isGeneral) return true;

    final classCollege = college?.trim().toLowerCase();
    return classCollege != null &&
        classCollege.isNotEmpty &&
        classCollege == userCollege.trim().toLowerCase();
  }

  @override
  List<Object?> get props => [
        id,
        title,
        description,
        mentorName,
        topic,
        audience,
        college,
        startsAt,
        endsAt,
        thumbnailKey,
        classCount,
      ];
}