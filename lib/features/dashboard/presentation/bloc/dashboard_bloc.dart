import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/features/dashboard/data/models/dashboard_models.dart';
import 'package:taskflow_mobile/features/dashboard/data/repositories/dashboard_repository.dart';

sealed class DashboardEvent extends Equatable {
  const DashboardEvent();

  @override
  List<Object?> get props => [];
}

class DashboardRequested extends DashboardEvent {
  const DashboardRequested({this.refresh = false});

  final bool refresh;

  @override
  List<Object?> get props => [refresh];
}

class AnalyticsRequested extends DashboardEvent {
  const AnalyticsRequested({
    this.period = 'week',
    this.projectId,
  });

  final String period;
  final String? projectId;

  @override
  List<Object?> get props => [period, projectId];
}

class DashboardReset extends DashboardEvent {
  const DashboardReset();
}

enum DashboardStatus { initial, loading, loaded, failure }

class DashboardState extends Equatable {
  const DashboardState({
    this.status = DashboardStatus.initial,
    this.summary,
    this.trends = const [],
    this.period = 'week',
    this.selectedProjectId,
    this.isTrendsLoading = false,
    this.errorMessage,
  });

  final DashboardStatus status;
  final DashboardSummaryModel? summary;
  final List<TaskTrendPointModel> trends;
  final String period;
  final String? selectedProjectId;
  final bool isTrendsLoading;
  final String? errorMessage;

  DashboardState copyWith({
    DashboardStatus? status,
    DashboardSummaryModel? summary,
    List<TaskTrendPointModel>? trends,
    String? period,
    String? selectedProjectId,
    bool clearSelectedProject = false,
    bool? isTrendsLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DashboardState(
      status: status ?? this.status,
      summary: summary ?? this.summary,
      trends: trends ?? this.trends,
      period: period ?? this.period,
      selectedProjectId: clearSelectedProject
          ? null
          : (selectedProjectId ?? this.selectedProjectId),
      isTrendsLoading: isTrendsLoading ?? this.isTrendsLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        summary,
        trends,
        period,
        selectedProjectId,
        isTrendsLoading,
        errorMessage,
      ];
}

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  DashboardBloc({required DashboardRepository dashboardRepository})
      : _dashboardRepository = dashboardRepository,
        super(const DashboardState()) {
    on<DashboardRequested>(_onDashboardRequested);
    on<AnalyticsRequested>(_onAnalyticsRequested);
    on<DashboardReset>((_, emit) => emit(const DashboardState()));
  }

  final DashboardRepository _dashboardRepository;

  Future<void> _onDashboardRequested(
    DashboardRequested event,
    Emitter<DashboardState> emit,
  ) async {
    if (!event.refresh || state.summary == null) {
      emit(state.copyWith(status: DashboardStatus.loading, clearError: true));
    }
    try {
      final summary = await _dashboardRepository.getSummary();
      emit(state.copyWith(
        status: DashboardStatus.loaded,
        summary: summary,
      ));
    } on Failure catch (f) {
      emit(state.copyWith(
        status: state.summary == null
            ? DashboardStatus.failure
            : DashboardStatus.loaded,
        errorMessage: f.message,
      ));
    }
  }

  Future<void> _onAnalyticsRequested(
    AnalyticsRequested event,
    Emitter<DashboardState> emit,
  ) async {
    emit(state.copyWith(
      isTrendsLoading: true,
      period: event.period,
      selectedProjectId: event.projectId,
      clearSelectedProject: event.projectId == null,
      clearError: true,
    ));
    try {
      final results = await Future.wait([
        _dashboardRepository.getSummary(projectId: event.projectId),
        _dashboardRepository.getTrends(
          period: event.period,
          projectId: event.projectId,
        ),
      ]);
      emit(state.copyWith(
        status: DashboardStatus.loaded,
        summary: results[0] as DashboardSummaryModel,
        trends: results[1] as List<TaskTrendPointModel>,
        isTrendsLoading: false,
      ));
    } on Failure catch (f) {
      emit(state.copyWith(
        isTrendsLoading: false,
        errorMessage: f.message,
      ));
    }
  }
}
