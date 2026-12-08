import 'model/faculty_model.dart';

enum FacultyAccess { notFaculty, allowed, blocked }

/// Pass the data of users/{uid}. A missing isActive counts as blocked.
FacultyAccess facultyAccessFor(Map<String, dynamic>? user) {
  if (user?['role'] != FacultyModel.facultyRole) {
    return FacultyAccess.notFaculty;
  }
  return user?['isActive'] == true
      ? FacultyAccess.allowed
      : FacultyAccess.blocked;
}
