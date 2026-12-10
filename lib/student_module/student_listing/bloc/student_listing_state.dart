import 'package:equatable/equatable.dart';
import 'package:game_edu/student_module/auth/data/user_model.dart';

enum StudentListingStatus { initial, loading, success, failure }

enum StudentListingTab { active, inactive }

final class StudentListingState extends Equatable {
  const StudentListingState({
    this.listStatus = StudentListingStatus.initial,
    this.students = const [],
    this.tab = StudentListingTab.active,
    this.searchQuery = '',
    this.busyUid,
    this.message,
    this.messageId = 0,
  });

  final StudentListingStatus listStatus;
  final List<UserModel> students;
  final StudentListingTab tab;
  final String searchQuery;

  /// uid of the student whose status is being changed right now.
  final String? busyUid;

  /// One-shot message for a SnackBar. A new [messageId] means a new message.
  final String? message;
  final int messageId;

  int get activeCount => students.where((s) => s.isActive).length;
  int get inactiveCount => students.length - activeCount;

  List<UserModel> get visibleStudents {
    final q = searchQuery.trim().toLowerCase();
    final wantActive = tab == StudentListingTab.active;

    return students.where((s) {
      if (s.isActive != wantActive) return false;
      if (q.isEmpty) return true;
      return s.fullName.toLowerCase().contains(q) ||
          (s.email ?? '').toLowerCase().contains(q) ||
          (s.phone ?? '').contains(q) ||
          s.studentId.toLowerCase().contains(q);
    }).toList();
  }

  StudentListingState copyWith({
    StudentListingStatus? listStatus,
    List<UserModel>? students,
    StudentListingTab? tab,
    String? searchQuery,
    String? busyUid,
    bool clearBusyUid = false,
    String? message,
  }) {
    return StudentListingState(
      listStatus: listStatus ?? this.listStatus,
      students: students ?? this.students,
      tab: tab ?? this.tab,
      searchQuery: searchQuery ?? this.searchQuery,
      busyUid: clearBusyUid ? null : busyUid ?? this.busyUid,
      message: message ?? this.message,
      messageId: message != null ? messageId + 1 : messageId,
    );
  }

  @override
  List<Object?> get props => [
        listStatus,
        students,
        tab,
        searchQuery,
        busyUid,
        message,
        messageId,
      ];
}
