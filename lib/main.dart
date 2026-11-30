import 'package:flutter/material.dart';
import 'package:taskflow_mobile/app/app.dart';
import 'package:taskflow_mobile/app/dependency_injection.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_event.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initDependencies();
  sl<AuthBloc>().add(const AppStarted());
  runApp(const TaskFlowApp());
}
