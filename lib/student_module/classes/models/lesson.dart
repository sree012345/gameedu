import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

String _text(Object? v) => (v ?? '').toString().trim();

DateTime? _date(Object? v) {
  if (v is Timestamp) return v.toDate();
  if (v is DateTime) return v;
  if (v is String) return DateTime.tryParse(v.trim());
  return null;
}

/// Where a class (lesson) is in time.
enum LessonTiming { upcoming, live, ended }

/// One video inside a lesson (class).
///
/// Stored in the lesson doc as an array field `videos`:
///   [ { id: "video_01", title: "Track Layout Overview",
///       url: "https://youtu.be/...", durationSeconds: 522,
///       thumbnailUrl: "https://.../picture.jpg" } ]
class LessonVideo extends Equatable {
  const LessonVideo({
    required this.id,
    required this.title,
    required this.url,
    this.durationSeconds,
    this.thumbnailUrl = '',
  });

  final String id;
  final String title;
  final String url;
  final int? durationSeconds;

  /// Picture shown in the video list (any https image link).
  /// Empty = YouTube thumbnail (for YouTube links) or a dark placeholder.
  final String thumbnailUrl;

  /// true when [url] is a usable http(s) link.
  bool get isValid {
    final uri = Uri.tryParse(url);
    return uri != null &&
        (uri.isScheme('http') || uri.isScheme('https')) &&
        uri.host.isNotEmpty;
  }

  /// 522 -> "8:42"
  String get durationLabel {
    final s = durationSeconds;
    if (s == null || s <= 0) return '';
    final m = s ~/ 60;
    final r = (s % 60).toString().padLeft(2, '0');
    return '$m:$r';
  }

  factory LessonVideo.fromMap(Map<String, dynamic> map, int index) {
    final seconds = map['durationSeconds'];
    final id = _text(map['id']);
    final title = _text(map['title']);

    return LessonVideo(
      id: id.isEmpty ? 'video_${index + 1}' : id,
      title: title.isEmpty ? 'Video ${index + 1}' : title,
      url: _text(map['url']),
      durationSeconds: seconds is num ? seconds.toInt() : null,
      thumbnailUrl: _text(map['thumbnailUrl']),
    );
  }

  @override
  List<Object?> get props => [id, title, url, durationSeconds, thumbnailUrl];
}

/// The assignment of a lesson.
///
/// Stored in the lesson doc as a map field `assignment`:
///   {
///     title: "Class Assignment",
///     instructions: "Design a track...",
///     dueDate: <Timestamp>,
///     url: "https://....pdf",
///     type: "pdf" | "doc" | "link",
///     isActive: true,
///     createdAt, updatedAt, createdBy   // ignored by the app
///   }
/// `url` can also be a Firebase Storage path or gs:// link.
///
/// Students only see the assignment when [isActive] is true.
class LessonAssignmentFile extends Equatable {
  const LessonAssignmentFile({
    required this.title,
    required this.url,
    required this.type,
    this.instructions = '',
    this.dueDate,
    this.isActive = false,
  });

  final String title;
  final String url;

  /// pdf | doc | link
  final String type;
  final String instructions;
  final DateTime? dueDate;

  /// Turned on by the teacher. false = hidden from students.
  final bool isActive;

  bool get hasFile => url.trim().isNotEmpty;
  bool get isValid => hasFile || instructions.isNotEmpty;

  /// true when the due date has passed.
  bool get isOverdue => dueDate != null && DateTime.now().isAfter(dueDate!);

  static String _guessType(String url) {
    final path = url.toLowerCase().split('?').first;
    if (path.endsWith('.pdf')) return 'pdf';
    if (path.endsWith('.doc') || path.endsWith('.docx')) return 'doc';
    return 'link';
  }

  factory LessonAssignmentFile.fromMap(Map<String, dynamic> map) {
    final url = _text(map['url']);
    final title = _text(map['title']);
    final type = _text(map['type']).toLowerCase();

    return LessonAssignmentFile(
      title: title.isEmpty ? 'Class Assignment' : title,
      url: url,
      type: type.isEmpty ? _guessType(url) : type,
      instructions: _text(map['instructions']),
      dueDate: _date(map['dueDate']),
      isActive: map['isActive'] == true,
    );
  }

  @override
  List<Object?> get props => [
    title,
    url,
    type,
    instructions,
    dueDate,
    isActive,
  ];
}

/// One lesson (class page) of a course:
/// `${env}_classes/{classId}/lessons/{lessonId}`.
class Lesson extends Equatable {
  const Lesson({
    required this.id,
    required this.title,
    required this.description,
    required this.videoUrl,
    required this.durationMinutes,
    required this.order,
    this.videos = const <LessonVideo>[],
    this.takeaways = const <String>[],
    this.imageUrl = '',
    this.startsAt,
    this.endsAt,
    this.meetLink = '',
    this.assignment,
  });

  final String id;
  final String title;
  final String description;

  /// Old single-video field. Used only when [videos] is empty.
  final String videoUrl;
  final int? durationMinutes;
  final int order;

  /// The lesson videos (Firestore array `videos`).
  final List<LessonVideo> videos;

  /// "Notes" bullets (Firestore array `keyTakeaways`).
  final List<String> takeaways;

  /// The ONE picture under the title (Firestore text field `imageUrl`).
  /// Empty = the course thumbnail is used.
  final String imageUrl;

  /// When this class starts / ends.
  final DateTime? startsAt;
  final DateTime? endsAt;

  /// Google Meet link of the class (Firestore text field `meetLink`).
  final String meetLink;

  /// The assignment (Firestore map field `assignment`).
  /// May be inactive. Use [activeAssignment] for what students should see.
  final LessonAssignmentFile? assignment;

  /// true when both start and end time are set.
  bool get hasSchedule => startsAt != null && endsAt != null;

  /// upcoming / live / ended, or null when the class has no schedule.
  LessonTiming? statusAt(DateTime now) {
    final s = startsAt;
    final e = endsAt;
    if (s == null || e == null) return null;
    if (now.isBefore(s)) return LessonTiming.upcoming;
    if (now.isBefore(e)) return LessonTiming.live;
    return LessonTiming.ended;
  }

  factory Lesson.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final order = d['order'];
    final minutes = d['durationMinutes'];

    final rawVideos = d['videos'];
    final videos = <LessonVideo>[];
    if (rawVideos is List) {
      for (var i = 0; i < rawVideos.length; i++) {
        final item = rawVideos[i];
        if (item is Map) {
          videos.add(LessonVideo.fromMap(Map<String, dynamic>.from(item), i));
        }
      }
    }

    final rawTakeaways = d['keyTakeaways'];
    final takeaways = rawTakeaways is List
        ? rawTakeaways.map(_text).where((e) => e.isNotEmpty).toList()
        : <String>[];

    LessonAssignmentFile? assignment;
    final rawAssignment = d['assignment'];
    if (rawAssignment is Map) {
      assignment = LessonAssignmentFile.fromMap(
        Map<String, dynamic>.from(rawAssignment),
      );
    } else if (rawAssignment is String && rawAssignment.trim().isNotEmpty) {
      // Old data: just a url string, no flag -> treat as active.
      assignment = LessonAssignmentFile.fromMap({
        'url': rawAssignment,
        'isActive': true,
      });
    }
    if (assignment != null && !assignment.isValid) assignment = null;

    return Lesson(
      id: doc.id,
      title: _text(d['title']),
      description: _text(d['description']),
      videoUrl: _text(d['videoUrl']),
      durationMinutes: minutes is num ? minutes.toInt() : null,
      order: order is num ? order.toInt() : 9999,
      videos: videos,
      takeaways: takeaways,
      imageUrl: _text(d['imageUrl']),
      startsAt: _date(d['startsAt']),
      endsAt: _date(d['endsAt']),
      meetLink: _text(d['meetLink']),
      assignment: assignment,
    );
  }

  /// The videos to show: the `videos` array, or (old data) the single
  /// `videoUrl` as one video.
  List<LessonVideo> get playlist {
    final list = videos.where((v) => v.isValid).toList();
    if (list.isNotEmpty) return list;

    final legacy = LessonVideo(
      id: '${id}_video',
      title: title.isEmpty ? 'Lesson video' : title,
      url: videoUrl,
      durationSeconds: durationMinutes == null ? null : durationMinutes! * 60,
    );
    return legacy.isValid ? [legacy] : const <LessonVideo>[];
  }

  bool get hasVideo => playlist.isNotEmpty;

  /// The assignment only when the teacher turned it on (isActive == true).
  LessonAssignmentFile? get activeAssignment {
    final a = assignment;
    return (a != null && a.isActive) ? a : null;
  }

  bool get hasAssignment => activeAssignment != null;

  @override
  List<Object?> get props => [
    id,
    title,
    description,
    videoUrl,
    durationMinutes,
    order,
    videos,
    takeaways,
    imageUrl,
    startsAt,
    endsAt,
    meetLink,
    assignment,
  ];
}