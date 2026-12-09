part of 'classes_bloc.dart';

sealed class ClassesEvent extends Equatable {
  const ClassesEvent();
  @override
  List<Object?> get props => [];
}

final class ClassesStarted extends ClassesEvent {
  const ClassesStarted();
}

final class ClassesRefreshed extends ClassesEvent {
  const ClassesRefreshed();
}

final class ClassesViewChanged extends ClassesEvent {
  const ClassesViewChanged(this.view);
  final ClassesView view;
  @override
  List<Object?> get props => [view];
}

final class ClassesSearchChanged extends ClassesEvent {
  const ClassesSearchChanged(this.query);
  final String query;
  @override
  List<Object?> get props => [query];
}

final class ClassesTopicSelected extends ClassesEvent {
  const ClassesTopicSelected(this.topic);
  final String? topic;
  @override
  List<Object?> get props => [topic];
}

/// "Register" pressed in the registration popup.
final class ClassesRegisterRequested extends ClassesEvent {
  const ClassesRegisterRequested(this.item);
  final ClassItem item;
  @override
  List<Object?> get props => [item];
}

/// Popup opened / cancelled: remove an old registration error.
final class ClassesRegisterErrorCleared extends ClassesEvent {
  const ClassesRegisterErrorCleared();
}