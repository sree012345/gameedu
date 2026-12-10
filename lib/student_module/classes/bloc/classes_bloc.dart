import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/class_item.dart';
import '../services/classes_service.dart';

part 'classes_event.dart';
part 'classes_state.dart';

class ClassesBloc extends Bloc<ClassesEvent, ClassesState> {
  ClassesBloc({required ClassesService service})
      : _service = service,
        super(const ClassesState()) {
    on<ClassesStarted>((e, emit) => _load(emit, showLoader: true));
    on<ClassesRefreshed>((e, emit) => _load(emit, showLoader: false));
    on<ClassesViewChanged>(
      (event, emit) {
        emit(
          state.copyWith(
            view: event.view,
            clearTopic: true,
          ),
        );
      },
    );
    on<ClassesSearchChanged>((e, emit) => emit(state.copyWith(query: e.query)));
    on<ClassesTopicSelected>(
      (e, emit) => emit(
        state.copyWith(topic: e.topic, clearTopic: e.topic == null),
      ),
    );
    on<ClassesRegisterRequested>(_onRegister);
    on<ClassesRegisterErrorCleared>(
      (e, emit) => emit(state.copyWith(clearRegisterError: true)),
    );
  }

  final ClassesService _service;
  int _loadId = 0;

  Future<void> _load(Emitter<ClassesState> emit, {required bool showLoader}) async {
    final loadId = ++_loadId;
    emit(state.copyWith(
      status: showLoader ? ClassesStatus.loading : state.status,
      refreshing: !showLoader,
      clearError: true,
    ));
    try {
      final items = await _service.fetchClasses();
      final registered = await _service.fetchRegisteredClassIds();
      if (emit.isDone || loadId != _loadId) return;
      emit(state.copyWith(
        status: ClassesStatus.loaded,
        items: items,
        refreshing: false,
        // Union: a failed registrations lookup never removes a known one.
        registeredIds: {...state.registeredIds, ...registered},
        clearTopic: !items.any((item) => item.topic == state.topic),
      ));
    } on ClassesFailure catch (e) {
      if (emit.isDone || loadId != _loadId) return;
      emit(state.copyWith(
        status: state.items.isEmpty ? ClassesStatus.failure : ClassesStatus.loaded,
        refreshing: false,
        error: e.message,
      ));
    }
  }

  Future<void> _onRegister(
    ClassesRegisterRequested event,
    Emitter<ClassesState> emit,
  ) async {
    final id = event.item.id;
    if (state.registeringId != null || state.isRegistered(id)) return;

    emit(state.copyWith(registeringId: id, clearRegisterError: true));

    try {
      await _service.registerForClass(event.item);
      emit(state.copyWith(
        registeredIds: {...state.registeredIds, id},
        clearRegistering: true,
      ));
    } on ClassesFailure catch (e) {
      emit(state.copyWith(clearRegistering: true, registerError: e.message));
    } catch (_) {
      emit(state.copyWith(
        clearRegistering: true,
        registerError: 'Could not register. Please try again.',
      ));
    }
  }
}