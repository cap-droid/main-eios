import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:eios/data/repositories/user_repository.dart';

import 'profile_event.dart';
import 'profile_state.dart';

class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  Future<void> _loadQueue = Future<void>.value();

  ProfileBloc({UserRepository? userRepository})
    : _userRepository = userRepository ?? UserRepository(),
      super(const ProfileState()) {
    on<ProfileStarted>(_onStarted);
    on<ProfileRefreshed>(_onRefreshed);
  }

  final UserRepository _userRepository;

  Future<void> _runLoadSequentially(Future<void> Function() action) {
    final future = _loadQueue.then((_) => action());
    _loadQueue = future.catchError((_) {});
    return future;
  }

  Future<void> _onStarted(
    ProfileStarted event,
    Emitter<ProfileState> emit,
  ) async {
    if (state.isLoading) return;

    await _runLoadSequentially(() async {
      emit(state.copyWith(status: ProfileStatus.loading, clearError: true));

      try {
        final user = await _userRepository.getUserProfile();
        emit(state.copyWith(status: ProfileStatus.loaded, user: user));
      } catch (error) {
        emit(
          state.copyWith(
            status: ProfileStatus.error,
            errorMessage: error.toString(),
          ),
        );
      }
    });
  }

  Future<void> _onRefreshed(
    ProfileRefreshed event,
    Emitter<ProfileState> emit,
  ) async {
    if (state.isLoading) return;

    await _runLoadSequentially(() async {
      emit(state.copyWith(status: ProfileStatus.loading, clearError: true));

      try {
        final user = await _userRepository.getUserProfile();
        emit(state.copyWith(status: ProfileStatus.loaded, user: user));
      } catch (error) {
        emit(
          state.copyWith(
            status: ProfileStatus.error,
            errorMessage: error.toString(),
          ),
        );
      }
    });
  }
}
