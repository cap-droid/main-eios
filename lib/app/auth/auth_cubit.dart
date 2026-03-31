import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:eios/data/repositories/auth_repository.dart';

enum AuthStatus { checking, authenticated, unauthenticated }

class AuthState {
  const AuthState({required this.status});

  final AuthStatus status;

  bool get isChecking => status == AuthStatus.checking;
  bool get isAuthenticated => status == AuthStatus.authenticated;

  AuthState copyWith({AuthStatus? status}) {
    return AuthState(status: status ?? this.status);
  }
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._authRepository)
    : super(const AuthState(status: AuthStatus.checking));

  final AuthRepository _authRepository;

  Future<void> restoreSession() async {
    emit(state.copyWith(status: AuthStatus.checking));

    final isAuthorized = await _authRepository.isAuthorized();
    emit(
      state.copyWith(
        status: isAuthorized
            ? AuthStatus.authenticated
            : AuthStatus.unauthenticated,
      ),
    );
  }

  Future<void> refreshSession() async {
    emit(state.copyWith(status: AuthStatus.authenticated));
  }

  Future<void> logOut() async {
    await _authRepository.logout();
    emit(state.copyWith(status: AuthStatus.unauthenticated));
  }

  Future<void> handleUnauthorized() async {
    await logOut();
  }
}
