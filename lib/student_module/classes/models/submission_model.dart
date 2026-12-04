import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

DateTime? _time(Object? v) => v is Timestamp ? v.toDate() : null;

/// The file the student chose on the phone.
class PickedWork extends Equatable {
  const PickedWork({required this.name, required this.path, required this.size});

  final String name;
  final String path;
  final int size;

  @override
  List<Object?> get props => [name, path, size];
}

/// `.../lessons/{lessonId}/submissions/{studentId}`
class AssignmentSubmission extends Equatable {
  const AssignmentSubmission({required this.fileName, this.submittedAt});

  final String fileName;
  final DateTime? submittedAt;

  factory AssignmentSubmission.fromMap(Map<String, dynamic> map) =>
      AssignmentSubmission(
        fileName: (map['fileName'] ?? 'Submitted file').toString(),
        submittedAt: _time(map['submittedAt']),
      );

  @override
  List<Object?> get props => [fileName, submittedAt];
}

/// `.../lessons/{lessonId}/results/{studentId}`
/// { studentId, published: true, marksObtained: 17, totalMarks: 20,
///   feedback: "Good work" }
class TeacherResult extends Equatable {
  const TeacherResult({
    required this.marksObtained,
    required this.totalMarks,
    this.feedback = '',
  });

  final num marksObtained;
  final num totalMarks;
  final String feedback;

  /// null when the marks are missing or not numbers.
  static TeacherResult? tryParse(Map<String, dynamic> map) {
    final marks = map['marksObtained'];
    final total = map['totalMarks'];
    if (map['published'] != true || marks is! num || total is! num) return null;
    return TeacherResult(
      marksObtained: marks,
      totalMarks: total,
      feedback: (map['feedback'] ?? '').toString().trim(),
    );
  }

  @override
  List<Object?> get props => [marksObtained, totalMarks, feedback];
}