import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:eios/app/auth/auth_cubit.dart';
import 'package:eios/core/network/api_service.dart';
import 'package:eios/data/repositories/auth_repository.dart';
import 'package:eios/data/repositories/brs_repository.dart';
import 'package:eios/data/repositories/timetable_repository.dart';
import 'package:eios/data/repositories/tests_repository.dart';
import 'package:eios/data/repositories/user_repository.dart';
import 'package:eios/presentation/screens/login/login_screen.dart';
import 'package:eios/presentation/screens/tabs_screen.dart';

class EiosApp extends StatelessWidget {
  const EiosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider(create: (_) => UserRepository()),
        RepositoryProvider(
          create: (context) =>
              AuthRepository(userRepository: context.read<UserRepository>()),
        ),
        RepositoryProvider(create: (_) => BrsRepository()),
        RepositoryProvider(create: (_) => TimetableRepository()),
        RepositoryProvider(create: (_) => TestsRepository()),
      ],
      child: BlocProvider(
        create: (context) {
          final authCubit = AuthCubit(context.read<AuthRepository>());
          ApiClient().setUnauthorizedHandler(authCubit.handleUnauthorized);
          authCubit.restoreSession();
          return authCubit;
        },
        child: MaterialApp(
          title: 'EIOS App',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
          home: const _AppView(),
        ),
      ),
    );
  }
}

class _AppView extends StatelessWidget {
  const _AppView();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        if (state.isChecking) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return state.isAuthenticated
            ? const TabsScreen()
            : const LoginScreen();
      },
    );
  }
}
