import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/features/activity/data/models/activity_log_model.dart';
import 'package:taskflow_mobile/features/activity/data/repositories/activity_repository.dart';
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
  const CommentAdded({
    required this.taskId,
    required this.userId,
    required this.message,
  });

  final String taskId;
  final String userId;
  final String message;

  @override
  List<Object?> get props => [taskId, userId, message];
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
  CommentsBloc({
    required CommentsRepository commentsRepository,
    ActivityRepository? activityRepository,
  })  : _commentsRepository = commentsRepository,
        _activityRepository = activityRepository,
        super(const CommentsState()) {
    on<CommentsRequested>(_onRequested);
    on<CommentAdded>(_onAdded);
  }

  final CommentsRepository _commentsRepository;
  final ActivityRepository? _activityRepository;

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
      final created = await _commentsRepository.addComment(
        taskId: event.taskId,
        userId: event.userId,
        message: event.message,
      );
      if (_activityRepository != null && event.userId.isNotEmpty) {
        try {
          await _activityRepository.logActivity(
            CreateActivityRequest(
              user: event.userId,
              task: event.taskId,
              action: ActivityAction.commented,
              entityType: ActivityEntityType.comment,
              description: 'Added a comment: "${event.message.trim()}"',
            ),
          );
        } catch (_) {}
      }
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
}
