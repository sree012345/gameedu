import 'package:equatable/equatable.dart';

import '../model/faculty_model.dart';
import 'faculty_state.dart';

abstract class FacultyEvent extends Equatable {
  const FacultyEvent();

  @override
  List<Object?> get props => [];
}

class FacultyListRequested extends FacultyEvent {
  const FacultyListRequested();
}

class FacultyRefreshRequested extends FacultyEvent {
  const FacultyRefreshRequested();
}

class FacultyTabChanged extends FacultyEvent {
  const FacultyTabChanged(this.tab);
  final FacultyTab tab;

  @override
  List<Object?> get props => [tab];
}

class FacultySearchChanged extends FacultyEvent {
  const FacultySearchChanged(this.query);
  final String query;

  @override
  List<Object?> get props => [query];
}

class FacultyCreateFormOpened extends FacultyEvent {
  const FacultyCreateFormOpened();
}

class FacultyEditFormOpened extends FacultyEvent {
  const FacultyEditFormOpened(this.faculty);
  final FacultyModel faculty;

  @override
  List<Object?> get props => [faculty];
}

class FacultyOptionsRetried extends FacultyEvent {
  const FacultyOptionsRetried();
}

class FacultyFieldChanged extends FacultyEvent {
  const FacultyFieldChanged(this.field, this.value);
  final FacultyField field;
  final String value;

  @override
  List<Object?> get props => [field, value];

  // Keeps the password out of bloc logs.
  @override
  bool get stringify => false;
}

class FacultyFormSubmitted extends FacultyEvent {
  const FacultyFormSubmitted();
}

class FacultyActiveStatusChanged extends FacultyEvent {
  const FacultyActiveStatusChanged(this.uid, {required this.isActive});
  final String uid;
  final bool isActive;

  @override
  List<Object?> get props => [uid, isActive];
}