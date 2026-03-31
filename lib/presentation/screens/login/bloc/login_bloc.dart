import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:eios/app/auth/auth_cubit.dart';
import 'package:eios/data/repositories/auth_repository.dart';

import 'login_event.dart';
import 'login_state.dart';

class LoginBloc extends Bloc<LoginEvent, LoginState> {
  LoginBloc({
    required AuthRepository authRepository,
    required AuthCubit authCubit,
  }) : _authRepository = authRepository,
       _authCubit = authCubit,
       super(const LoginState()) {
    on<LoginInputChanged>(_onInputChanged);
    on<LoginSubmitted>(_onSubmitted);
  }

  final AuthRepository _authRepository;
  final AuthCubit _authCubit;

  void _onInputChanged(LoginInputChanged event, Emitter<LoginState> emit) {
    if (!state.hasError) {
      return;
    }

    emit(
      state.copyWith(
        status: LoginStatus.initial,
        errorMessage: '',
      ),
    );
  }

  Future<void> _onSubmitted(
    LoginSubmitted event,
    Emitter<LoginState> emit,
  ) async {
    emit(state.copyWith(status: LoginStatus.loading, errorMessage: ''));

    final success = await _authRepository.login(
      event.email.trim(),
      event.password,
    );

    if (!success) {
      emit(
        state.copyWith(
          status: LoginStatus.error,
          errorMessage: 'Неверный логин или пароль',
        ),
      );
      return;
    }

    await _authCubit.refreshSession();
    emit(state.copyWith(status: LoginStatus.success));
  }
}
