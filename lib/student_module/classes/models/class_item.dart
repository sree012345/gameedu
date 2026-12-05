import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum ClassStatus {
  live,
  upcoming,
  ended,
}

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

  // Audience: general or college.
  final String audience;

  // College code.
  final String? college;

  final DateTime startsAt;
  final DateTime endsAt;
  final String thumbnailKey;

  final int? classCount;

  static String _s(Object? value) =>
      (value ?? '').toString().trim();

  static String _normalize(String? value) =>
      (value ?? '').trim().toLowerCase();

  // ─────────────────────────────────────
  // Firestore mapping
  // ─────────────────────────────────────

  static ClassItem? tryFromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();

    if (data == null) return null;

    final starts = data['startsAt'];
    final ends = data['endsAt'];

    if (starts is! Timestamp ||
        ends is! Timestamp) {
      return null;
    }

    final audience = _s(data['audience']);

    final collegeData = data['college'];

    // Support both string and map structures.
    final college = collegeData is Map
        ? _s(collegeData['code'])
        : _s(collegeData);

    final count = data['classCount'];

    return ClassItem(
      id: doc.id,

      title: _s(data['title']),

      description: _s(data['description']),

      mentorName: _s(data['mentorName']),

      topic: _s(data['topic']),

      audience: audience.isEmpty
          ? 'general'
          : audience,

      college: college.isEmpty
          ? null
          : college,

      startsAt: starts.toDate(),

      endsAt: ends.toDate(),

      thumbnailKey: _s(data['thumbnailKey']),

      classCount: count is int && count >= 0
          ? count
          : null,
    );
  }

  // ─────────────────────────────────────
  // Class audience
  // ─────────────────────────────────────

  bool get isGeneral =>
      _normalize(audience) == 'general';

  bool get isCollegeClass =>
      !isGeneral &&
      _normalize(college).isNotEmpty;

  String get collegeCode =>
      college?.trim() ?? '';

  // ─────────────────────────────────────
  // College matching
  // ─────────────────────────────────────

  bool belongsToCollege(String userCollegeCode) {
    final classCode = _normalize(college);

    final studentCode = _normalize(
      userCollegeCode,
    );

    if (isGeneral ||
        classCode.isEmpty ||
        studentCode.isEmpty) {
      return false;
    }

    return classCode == studentCode;
  }

  // All Classes:
  // General + student's college classes.

  bool isVisibleTo(String userCollegeCode) {
    if (isGeneral) return true;

    return belongsToCollege(userCollegeCode);
  }

  // ─────────────────────────────────────
  // Class duration
  // ─────────────────────────────────────

  Duration get duration =>
      endsAt.difference(startsAt);

  // ─────────────────────────────────────
  // Topic
  // ─────────────────────────────────────

  String get topicLabel =>
      topicToLabel(topic);

  static String topicToLabel(String topic) {
    return topic
        .split('_')
        .where((word) => word.isNotEmpty)
        .map(
          (word) =>
              '${word[0].toUpperCase()}${word.substring(1)}',
        )
        .join(' ');
  }

  // ─────────────────────────────────────
  // Class status
  // ─────────────────────────────────────

  ClassStatus statusAt(DateTime now) {
    if (now.isBefore(startsAt)) {
      return ClassStatus.upcoming;
    }

    if (now.isBefore(endsAt)) {
      return ClassStatus.live;
    }

    return ClassStatus.ended;
  }

  // ─────────────────────────────────────
  // Equatable
  // ─────────────────────────────────────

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