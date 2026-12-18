import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'config/app_theme.dart';
import 'cubits/auth_cubit.dart';
import 'cubits/auth_state.dart';
import 'cubits/book_cubit.dart';
import 'cubits/book_state.dart';
import 'cubits/connectivity_cubit.dart';
import 'cubits/loan_cubit.dart';
import 'cubits/loan_state.dart';
import 'cubits/theme_cubit.dart';
import 'pages/home_page.dart';
import 'services/api_service.dart';
import 'services/local_db.dart';
import 'utils/helpers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final db = LocalDb.instance;
  final savedTheme = await ThemeCubit.loadSavedTheme(db);

  runApp(
    SiPustakaApp(
      api: ApiService(db: db),
      db: db,
      initialTheme: savedTheme,
    ),
  );
}

class SiPustakaApp extends StatelessWidget {
  final ApiService api;
  final LocalDb db;
  final ThemeMode initialTheme;

  const SiPustakaApp({
    super.key,
    required this.api,
    required this.db,
    required this.initialTheme,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ThemeCubit(db, initialTheme)),
        BlocProvider(create: (_) => ConnectivityCubit()..startMonitoring()),
        BlocProvider(create: (_) => AuthCubit(api)..checkLogin()),
        BlocProvider(create: (_) => BookCubit(api, db)..loadBooks()),
        BlocProvider(create: (_) => LoanCubit(api, db)),
      ],
      child: MultiBlocListener(
        listeners: [
          BlocListener<AuthCubit, AuthState>(
            listenWhen: (previous, current) =>
                previous.user != current.user || current.message != null,
            listener: (context, state) {
              if (state.message != null) {
                showMessage(state.message!, isError: state.isError);
              }
              if (state.isLoggedIn) {
                context.read<LoanCubit>().loadLoans();
              } else if (!state.isChecking && !state.isLoading) {
                context.read<LoanCubit>().clearLoans();
              }
            },
          ),
          BlocListener<BookCubit, BookState>(
            listenWhen: (previous, current) => current.message != null,
            listener: (context, state) {
              showMessage(state.message!, isError: state.isError);
            },
          ),
          BlocListener<LoanCubit, LoanState>(
            listenWhen: (previous, current) => current.message != null,
            listener: (context, state) {
              showMessage(state.message!, isError: state.isError);
            },
          ),
          BlocListener<ConnectivityCubit, bool>(
            listenWhen: (previous, current) => previous != current,
            listener: (context, isOnline) {
              if (isOnline) {
                context.read<AuthCubit>().checkLogin();
                context.read<BookCubit>().syncBooks(notify: true);
                if (context.read<AuthCubit>().state.isLoggedIn) {
                  context.read<LoanCubit>().syncLoans();
                }
              } else {
                showMessage(
                  'Anda sedang offline, menampilkan data tersimpan',
                  isError: true,
                );
              }
            },
          ),
        ],
        child: BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, themeMode) {
            return MaterialApp(
              title: 'SiPustaka',
              debugShowCheckedModeBanner: false,
              scaffoldMessengerKey: messengerKey,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: themeMode,
              home: const HomePage(),
            );
          },
        ),
      ),
    );
  }
}
