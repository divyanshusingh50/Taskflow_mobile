import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/features/comments/data/models/comment_model.dart';
import 'package:taskflow_mobile/features/comments/data/repositories/comments_repository.dart';

sealed class CommentsEvent extends Equatable {
  const CommentsEvent();

  @override
  List<Object?> get props => [];
}

class CommentsRequested extends CommentsEvent {
  const CommentsRequested(this.taskId);

  final String taskId;

  @override
  List<Object?> get props => [taskId];
}

class CommentAdded extends CommentsEvent {
  const CommentAdded({required this.taskId, required this.message});

  final String taskId;
  final String message;

  @override
  List<Object?> get props => [taskId, message];
}

class CommentEdited extends CommentsEvent {
  const CommentEdited({required this.commentId, required this.message});

  final String commentId;
  final String message;

  @override
  List<Object?> get props => [commentId, message];
}

class CommentDeleted extends CommentsEvent {
  const CommentDeleted(this.commentId);

  final String commentId;

  @override
  List<Object?> get props => [commentId];
}

enum CommentsStatus { initial, loading, loaded, empty, submitting, failure }

class CommentsState extends Equatable {
  const CommentsState({
    this.status = CommentsStatus.initial,
    this.comments = const [],
    this.errorMessage,
  });

  final CommentsStatus status;
  final List<CommentModel> comments;
  final String? errorMessage;

  CommentsState copyWith({
    CommentsStatus? status,
    List<CommentModel>? comments,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CommentsState(
      status: status ?? this.status,
      comments: comments ?? this.comments,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, comments, errorMessage];
}

class CommentsBloc extends Bloc<CommentsEvent, CommentsState> {
  CommentsBloc({required CommentsRepository commentsRepository})
      : _commentsRepository = commentsRepository,
        super(const CommentsState()) {
    on<CommentsRequested>(_onRequested);
    on<CommentAdded>(_onAdded);
    on<CommentEdited>(_onEdited);
    on<CommentDeleted>(_onDeleted);
  }

  final CommentsRepository _commentsRepository;

  Future<void> _onRequested(
    CommentsRequested event,
    Emitter<CommentsState> emit,
  ) async {
    emit(state.copyWith(status: CommentsStatus.loading, clearError: true));
    try {
      final result = await _commentsRepository.getComments(event.taskId);
      emit(state.copyWith(
        status: result.items.isEmpty
            ? CommentsStatus.empty
            : CommentsStatus.loaded,
        comments: result.items,
      ));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: CommentsStatus.failure,
        errorMessage: f.message,
      ));
    }
  }

  Future<void> _onAdded(
    CommentAdded event,
    Emitter<CommentsState> emit,
  ) async {
    emit(state.copyWith(status: CommentsStatus.submitting, clearError: true));
    try {
      final created =
          await _commentsRepository.addComment(event.taskId, event.message);
      final updated = [...state.comments, created];
      emit(state.copyWith(status: CommentsStatus.loaded, comments: updated));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: state.comments.isEmpty
            ? CommentsStatus.empty
            : CommentsStatus.loaded,
        errorMessage: f.message,
      ));
    }
  }

  Future<void> _onEdited(
    CommentEdited event,
    Emitter<CommentsState> emit,
  ) async {
    emit(state.copyWith(status: CommentsStatus.submitting, clearError: true));
    try {
      final updatedComment = await _commentsRepository.updateComment(
        event.commentId,
        event.message,
      );
      final updated = state.comments
          .map((c) => c.id == event.commentId ? updatedComment : c)
          .toList();
      emit(state.copyWith(status: CommentsStatus.loaded, comments: updated));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: CommentsStatus.loaded,
        errorMessage: f.message,
      ));
    }
  }

  Future<void> _onDeleted(
    CommentDeleted event,
    Emitter<CommentsState> emit,
  ) async {
    emit(state.copyWith(status: CommentsStatus.submitting, clearError: true));
    try {
      await _commentsRepository.deleteComment(event.commentId);
      final updated =
          state.comments.where((c) => c.id != event.commentId).toList();
      emit(state.copyWith(
        status: updated.isEmpty ? CommentsStatus.empty : CommentsStatus.loaded,
        comments: updated,
      ));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: CommentsStatus.loaded,
        errorMessage: f.message,
      ));
    }
  }
}
