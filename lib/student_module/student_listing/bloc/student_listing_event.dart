import 'package:equatable/equatable.dart';

import 'student_listing_state.dart';

sealed class StudentListingEvent extends Equatable {
  const StudentListingEvent();

  @override
  List<Object?> get props => [];
}

final class StudentListingRequested extends StudentListingEvent {
  const StudentListingRequested();
}

final class StudentListingRefreshRequested extends StudentListingEvent {
  const StudentListingRefreshRequested();
}

final class StudentListingTabChanged extends StudentListingEvent {
  const StudentListingTabChanged(this.tab);
  final StudentListingTab tab;

  @override
  List<Object?> get props => [tab];
}

final class StudentListingSearchChanged extends StudentListingEvent {
  const StudentListingSearchChanged(this.query);
  final String query;

  @override
  List<Object?> get props => [query];
}

final class StudentListingActiveStatusChanged extends StudentListingEvent {
  const StudentListingActiveStatusChanged(this.uid, {required this.isActive});
  final String uid;
  final bool isActive;

  @override
  List<Object?> get props => [uid, isActive];
}
