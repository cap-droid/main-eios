import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:eios/core/exceptions/app_exceptions.dart';
import 'package:eios/data/models/message.dart';
import 'package:eios/data/repositories/auth_repository.dart';
import 'package:eios/data/repositories/brs_repository.dart';
import 'package:eios/data/repositories/user_repository.dart';

import 'messages_event.dart';
import 'messages_state.dart';

class MessagesBloc extends Bloc<MessagesEvent, MessagesState> {
  MessagesBloc({
    required this.disciplineId,
    required BrsRepository brsRepository,
    required UserRepository userRepository,
    required AuthRepository authRepository,
  }) : _brsRepository = brsRepository,
       _userRepository = userRepository,
       _authRepository = authRepository,
       super(const MessagesState()) {
    on<MessagesStarted>(_onStarted);
    on<MessagesRefreshed>(_onRefreshed);
    on<MessageSent>(_onSent);
    on<MessageDeleted>(_onDeleted);
    on<MessagesSnackBarDismissed>(_onSnackBarDismissed);
  }

  final int disciplineId;
  final BrsRepository _brsRepository;
  final UserRepository _userRepository;
  final AuthRepository _authRepository;

  Future<String?> _resolveUserId() async {
    String? savedId = await _authRepository.getSavedUserId();
    debugPrint('DEBUG: SharedPreferences user_id = "$savedId"');

    if (savedId == null || savedId == '0' || savedId.isEmpty) {
      final profile = await _userRepository.getUserProfile();
      savedId = profile.id;
      debugPrint('DEBUG: Профиль user_id = "$savedId"');
    }

    return savedId;
  }

  Future<List<Message>> _fetchSorted() async {
    final messages = await _brsRepository.getMessages(
      disciplineId: disciplineId,
    );

    messages.sort((a, b) {
      if (a.createDate == null || b.createDate == null) return 0;
      try {
        return DateTime.parse(a.createDate!).compareTo(
          DateTime.parse(b.createDate!),
        );
      } catch (_) {
        return 0;
      }
    });

    return messages;
  }

  Future<void> _onStarted(
    MessagesStarted event,
    Emitter<MessagesState> emit,
  ) async {
    emit(state.copyWith(status: MessagesStatus.loading, clearError: true));

    try {
      final results = await Future.wait([
        _resolveUserId(),
        _fetchSorted(),
      ]);

      emit(
        state.copyWith(
          status: MessagesStatus.loaded,
          currentUserId: results[0] as String?,
          messages: results[1] as List<Message>,
          shouldScrollToBottom: true,
        ),
      );
    } on ForbiddenException {
      emit(
        state.copyWith(
          status: MessagesStatus.error,
          errorMessage: 'У вас нет доступа к этой дисциплине',
        ),
      );
    } on NotFoundException {
      emit(
        state.copyWith(
          status: MessagesStatus.error,
          errorMessage: 'Дисциплина не найдена',
        ),
      );
    } on AppException catch (error) {
      emit(
        state.copyWith(
          status: MessagesStatus.error,
          errorMessage: error.message,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: MessagesStatus.error,
          errorMessage: 'Произошла ошибка: $error',
        ),
      );
    }
  }

  Future<void> _onRefreshed(
    MessagesRefreshed event,
    Emitter<MessagesState> emit,
  ) async {
    try {
      final messages = await _fetchSorted();
      emit(
        state.copyWith(
          status: MessagesStatus.loaded,
          messages: messages,
          clearError: true,
          shouldScrollToBottom: true,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          snackBarMessage: 'Ошибка обновления: $error',
          snackBarIsError: true,
        ),
      );
    }
  }

  Future<void> _onSent(
    MessageSent event,
    Emitter<MessagesState> emit,
  ) async {
    final text = event.text.trim();
    if (text.isEmpty) {
      emit(
        state.copyWith(
          snackBarMessage: 'Сообщение не может быть пустым',
          snackBarIsError: true,
        ),
      );
      return;
    }

    emit(state.copyWith(isSending: true));

    try {
      await _brsRepository.sendMessage(
        disciplineId: disciplineId,
        messageText: text,
      );

      final messages = await _fetchSorted();

      emit(
        state.copyWith(
          isSending: false,
          messages: messages,
          shouldScrollToBottom: true,
        ),
      );
    } on BadRequestException {
      emit(
        state.copyWith(
          isSending: false,
          snackBarMessage: 'Сообщение не должно быть пустым',
          snackBarIsError: true,
        ),
      );
    } on ForbiddenException {
      emit(
        state.copyWith(
          isSending: false,
          snackBarMessage: 'У вас нет доступа к этой дисциплине',
          snackBarIsError: true,
        ),
      );
    } on NotFoundException {
      emit(
        state.copyWith(
          isSending: false,
          snackBarMessage: 'Дисциплина не найдена',
          snackBarIsError: true,
        ),
      );
    } on AppException catch (error) {
      emit(
        state.copyWith(
          isSending: false,
          snackBarMessage: error.message,
          snackBarIsError: true,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          isSending: false,
          snackBarMessage: 'Ошибка отправки: $error',
          snackBarIsError: true,
        ),
      );
    }
  }

  Future<void> _onDeleted(
    MessageDeleted event,
    Emitter<MessagesState> emit,
  ) async {
    try {
      await _brsRepository.deleteMessage(id: event.messageId);
      final messages = await _fetchSorted();

      emit(
        state.copyWith(
          messages: messages,
          snackBarMessage: 'Сообщение удалено',
          snackBarIsError: false,
        ),
      );
    } on ForbiddenException {
      emit(
        state.copyWith(
          snackBarMessage: 'Вы не можете удалить чужое сообщение',
          snackBarIsError: true,
        ),
      );
    } on NotFoundException {
      emit(
        state.copyWith(
          snackBarMessage: 'Сообщение не найдено',
          snackBarIsError: true,
        ),
      );
    } on AppException catch (error) {
      emit(
        state.copyWith(
          snackBarMessage: error.message,
          snackBarIsError: true,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          snackBarMessage: 'Ошибка удаления: $error',
          snackBarIsError: true,
        ),
      );
    }
  }

  void _onSnackBarDismissed(
    MessagesSnackBarDismissed event,
    Emitter<MessagesState> emit,
  ) {
    emit(state.copyWith(clearSnackBar: true));
  }
}
