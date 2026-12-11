import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

/// Study material of a class: a file/link, or a text note.
///
/// Stored in the lesson doc as an array field `materials`:
///   [ { title: "Class notes", url: "https://....pdf", type: "pdf" },
///     { title: "Summary", type: "text", content: "A game loop is..." } ]
/// `url` can also be a Firebase Storage path or gs:// link.
class LessonMaterial extends Equatable {
  const LessonMaterial({
    required this.title,
    required this.url,
    required this.type,
    this.content = '',
  });

  final String title;
  final String url;

  /// pdf | doc | ppt | xls | link | text
  final String type;

  /// Body of a text note.
  final String content;

  bool get isText => type == 'text';
  bool get isValid => isText ? content.isNotEmpty : url.trim().isNotEmpty;

  static String _guessType(String url) {
    final path = url.toLowerCase().split('?').first;
    if (path.endsWith('.pdf')) return 'pdf';
    if (path.endsWith('.doc') || path.endsWith('.docx')) return 'doc';
    if (path.endsWith('.ppt') || path.endsWith('.pptx')) return 'ppt';
    if (path.endsWith('.xls') ||
        path.endsWith('.xlsx') ||
        path.endsWith('.csv')) {
      return 'xls';
    }
    return 'link';
  }

  factory LessonMaterial.fromMap(Map<String, dynamic> map) {
    final url = (map['url'] ?? '').toString().trim();
    final title = (map['title'] ?? '').toString().trim();
    final content = (map['content'] ?? '').toString().trim();
    var type = (map['type'] ?? '').toString().trim().toLowerCase();

    if (type.isEmpty) {
      type = url.isEmpty && content.isNotEmpty ? 'text' : _guessType(url);
    }

    return LessonMaterial(
      title: title.isEmpty ? 'Study material' : title,
      url: url,
      type: type,
      content: content,
    );
  }

  @override
  List<Object?> get props => [title, url, type, content];
}

/// The student's submission of a lesson assignment.
/// Saved inside the progress d oc under `assignments.{lessonId}`.
class AssignmentSubmission extends Equatable {
  const AssignmentSubmission({this.submittedAt});

  final DateTime? submittedAt;

  Map<String, dynamic> toMap() => {
    'submitted': true,
    'submittedAt': FieldValue.serverTimestamp(),
  };

  factory AssignmentSubmission.fromMap(Map<String, dynamic> map) {
    final t = map['submittedAt'];
    return AssignmentSubmission(
      submittedAt: t is Timestamp ? t.toDate() : null,
    );
  }

  @override
  List<Object?> get props => [submittedAt];
}

/// The user's progress in one class (course).
class ClassProgress extends Equatable {
  const ClassProgress({
    this.completedIds = const <String>{},
    this.submissions = const <String, AssignmentSubmission>{},
  });

  /// Lessons whose video was watched.
  final Set<String> completedIds;

  /// lessonId -> submitted assignment.
  final Map<String, AssignmentSubmission> submissions;

  @override
  List<Object?> get props => [completedIds, submissions];
}

/// Extra study materials of one lesson.
class LessonExtras {
  const LessonExtras({this.materials = const <LessonMaterial>[]});

  final List<LessonMaterial> materials;
}