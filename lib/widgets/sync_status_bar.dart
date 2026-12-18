import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/app_theme.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/book_cubit.dart';
import '../cubits/connectivity_cubit.dart';
import '../cubits/loan_cubit.dart';
import '../cubits/theme_cubit.dart';
import '../utils/helpers.dart';

class SyncStatusBar extends StatelessWidget {
  const SyncStatusBar({super.key});

  @override
  Widget build(BuildContext context) {
    final isOnline = context.watch<ConnectivityCubit>().state;
    final bookState = context.watch<BookCubit>().state;
    final loanState = context.watch<LoanCubit>().state;
    final isDark = context.watch<ThemeCubit>().isDark;

    final offline = !isOnline || bookState.isOffline || loanState.isOffline;
    final isSyncing = bookState.isSyncing || loanState.isSyncing;
    final color = offline ? AppColors.danger : AppColors.success;

    final String text;
    if (isSyncing) {
      text = 'Menyinkronkan data...';
    } else if (offline) {
      text = 'Offline • data terakhir ${formatTanggal(bookState.lastSync)}';
    } else {
      text = 'Online • sinkron ${formatTanggal(bookState.lastSync)}';
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
      child: Row(
        children: [
          Icon(
            offline ? Icons.cloud_off_rounded : Icons.cloud_done_rounded,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (isSyncing)
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton(
              tooltip: 'Sinkronkan sekarang',
              icon: const Icon(Icons.sync_rounded),
              onPressed: () {
                context.read<BookCubit>().syncBooks(notify: true);
                if (context.read<AuthCubit>().state.isLoggedIn) {
                  context.read<LoanCubit>().syncLoans();
                }
              },
            ),
          IconButton(
            tooltip: isDark ? 'Mode terang' : 'Mode gelap',
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
            onPressed: () => context.read<ThemeCubit>().toggleTheme(),
          ),
        ],
      ),
    );
  }
}
