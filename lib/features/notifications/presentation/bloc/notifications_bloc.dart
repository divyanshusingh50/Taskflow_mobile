import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:taskflow_mobile/core/constants/app_constants.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/features/notifications/data/models/notification_model.dart';
import 'package:taskflow_mobile/features/notifications/data/repositories/notifications_repository.dart';

sealed class NotificationsEvent extends Equatable {
  const NotificationsEvent();

  @override
  List<Object?> get props => [];
}

class NotificationsRequested extends NotificationsEvent {
  const NotificationsRequested({
    required this.recipientId,
    this.refresh = false,
  });

  final String recipientId;
  final bool refresh;

  @override
  List<Object?> get props => [recipientId, refresh];
}

class NotificationsNextPageRequested extends NotificationsEvent {
  const NotificationsNextPageRequested();
}

class NotificationUnreadCountRequested extends NotificationsEvent {
  const NotificationUnreadCountRequested({required this.recipientId});

  final String recipientId;

  @override
  List<Object?> get props => [recipientId];
}

class NotificationMarkedRead extends NotificationsEvent {
  const NotificationMarkedRead({
    required this.notificationId,
    this.recipientId,
  });

  final String notificationId;
  final String? recipientId;

  @override
  List<Object?> get props => [notificationId, recipientId];
}

class AllNotificationsMarkedRead extends NotificationsEvent {
  const AllNotificationsMarkedRead({required this.recipientId});

  final String recipientId;

  @override
  List<Object?> get props => [recipientId];
}

enum NotificationsLoadStatus { initial, loading, loaded, empty, failure }

class NotificationsState extends Equatable {
  const NotificationsState({
    this.status = NotificationsLoadStatus.initial,
    this.items = const [],
    this.meta,
    this.unreadCount = 0,
    this.isLoadingMore = false,
    this.errorMessage,
  });

  final NotificationsLoadStatus status;
  final List<NotificationModel> items;
  final PaginationMeta? meta;
  final int unreadCount;
  final bool isLoadingMore;
  final String? errorMessage;

  bool get hasMore => meta?.hasNextPage ?? false;

  NotificationsState copyWith({
    NotificationsLoadStatus? status,
    List<NotificationModel>? items,
    PaginationMeta? meta,
    int? unreadCount,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
  }) {
    return NotificationsState(
      status: status ?? this.status,
      items: items ?? this.items,
      meta: meta ?? this.meta,
      unreadCount: unreadCount ?? this.unreadCount,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        items,
        meta,
        unreadCount,
        isLoadingMore,
        errorMessage,
      ];
}

class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  NotificationsBloc({required NotificationsRepository notificationsRepository})
      : _notificationsRepository = notificationsRepository,
        super(const NotificationsState()) {
    on<NotificationsRequested>(_onRequested);
    on<NotificationsNextPageRequested>(_onNextPage);
    on<NotificationUnreadCountRequested>(_onUnreadCountRequested);
    on<NotificationMarkedRead>(_onMarkedRead);
    on<AllNotificationsMarkedRead>(_onMarkAllRead);
  }

  final NotificationsRepository _notificationsRepository;
  String _lastRecipientId = '';

  Future<void> _onRequested(
    NotificationsRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    _lastRecipientId = event.recipientId;
    if (event.recipientId.isEmpty) {
      emit(state.copyWith(status: NotificationsLoadStatus.empty, items: const []));
      return;
    }
    if (!event.refresh || state.items.isEmpty) {
      emit(state.copyWith(
        status: NotificationsLoadStatus.loading,
        clearError: true,
      ));
    }
    try {
      final results = await Future.wait([
        _notificationsRepository.getNotifications(
          recipientId: event.recipientId,
          page: 1,
          limit: AppConstants.defaultPageSize,
        ),
        _notificationsRepository.getUnreadCount(
          recipientId: event.recipientId,
        ),
      ]);
      final page = results[0] as PaginatedResponse<NotificationModel>;
      final unread = results[1] as int;
      emit(state.copyWith(
        status: page.items.isEmpty
            ? NotificationsLoadStatus.empty
            : NotificationsLoadStatus.loaded,
        items: page.items,
        meta: page.meta,
        unreadCount: unread,
        isLoadingMore: false,
      ));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: state.items.isEmpty
            ? NotificationsLoadStatus.failure
            : NotificationsLoadStatus.loaded,
        isLoadingMore: false,
        errorMessage: f.message,
      ));
    }
  }

  Future<void> _onNextPage(
    NotificationsNextPageRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    if (state.isLoadingMore || !state.hasMore || _lastRecipientId.isEmpty) {
      return;
    }
    final nextPage = (state.meta?.page ?? 1) + 1;
    emit(state.copyWith(isLoadingMore: true, clearError: true));
    try {
      final page = await _notificationsRepository.getNotifications(
        recipientId: _lastRecipientId,
        page: nextPage,
        limit: AppConstants.defaultPageSize,
      );
      final updated = [...state.items, ...page.items];
      emit(state.copyWith(
        status: NotificationsLoadStatus.loaded,
        items: updated,
        meta: page.meta,
        isLoadingMore: false,
      ));
    } on Failure catch (f) {
      emit(state.copyWith(isLoadingMore: false, errorMessage: f.message));
    }
  }

  Future<void> _onUnreadCountRequested(
    NotificationUnreadCountRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    if (event.recipientId.isEmpty) return;
    _lastRecipientId = event.recipientId;
    try {
      final count = await _notificationsRepository.getUnreadCount(
        recipientId: event.recipientId,
      );
      emit(state.copyWith(unreadCount: count));
    } catch (_) {}
  }

  Future<void> _onMarkedRead(
    NotificationMarkedRead event,
    Emitter<NotificationsState> emit,
  ) async {
    try {
      final updatedItem = await _notificationsRepository.markAsRead(
        event.notificationId,
        recipientId: event.recipientId ?? _lastRecipientId,
      );
      var wasUnread = false;
      final updatedList = state.items.map((n) {
        if (n.id == event.notificationId) {
          if (!n.isRead) wasUnread = true;
          return updatedItem;
        }
        return n;
      }).toList();
      final nextUnread =
          wasUnread && state.unreadCount > 0 ? state.unreadCount - 1 : state.unreadCount;
      emit(state.copyWith(items: updatedList, unreadCount: nextUnread));
    } on Failure catch (f) {
      emit(state.copyWith(errorMessage: f.message));
    }
  }

  Future<void> _onMarkAllRead(
    AllNotificationsMarkedRead event,
    Emitter<NotificationsState> emit,
  ) async {
    try {
      await _notificationsRepository.markAllAsRead(
        recipientId: event.recipientId,
      );
      final updatedList =
          state.items.map((n) => n.copyWith(isRead: true)).toList();
      emit(state.copyWith(items: updatedList, unreadCount: 0));
    } on Failure catch (f) {
      emit(state.copyWith(errorMessage: f.message));
    }
  }
}
