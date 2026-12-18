import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/app_theme.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/auth_state.dart';
import '../cubits/book_cubit.dart';
import '../cubits/book_state.dart';
import '../cubits/loan_cubit.dart';
import '../cubits/loan_state.dart';
import '../models/loan.dart';
import '../models/user.dart';
import '../widgets/book_card.dart';
import '../widgets/home_header.dart';
import '../widgets/info_view.dart';
import '../widgets/loan_card.dart';
import '../widgets/sync_status_bar.dart';
import 'book_detail_page.dart';
import 'book_form_page.dart';
import 'login_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tabIndex = 0; // 0 = Katalog Buku, 1 = Peminjaman
  bool _onlyMineLoans = true;

  void _openLogin() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }

  void _openAddBook() {
    final isLoggedIn = context.read<AuthCubit>().state.isLoggedIn;
    if (!isLoggedIn) {
      _openLogin();
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const BookFormPage()),
    );
  }

  void _showProfile(User user) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 22),
              Container(
                width: 72,
                height: 72,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  gradient: AppColors.mainGradient,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                user.name,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                user.email,
                style: const TextStyle(color: AppColors.textGrey),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    context.read<AuthCubit>().logout();
                  },
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Logout'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: AppColors.danger),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmDeleteLoan(Loan loan) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: const Icon(
          Icons.delete_forever_rounded,
          color: AppColors.danger,
          size: 46,
        ),
        title: const Text('Hapus Peminjaman?'),
        content: Text(
          'Data peminjaman "${loan.book?.judul ?? 'Buku #${loan.bookId}'}" akan dihapus.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (yakin != true || !mounted) return;
    final bookCubit = context.read<BookCubit>();
    final ok = await context.read<LoanCubit>().deleteLoan(loan.id);
    if (ok) await bookCubit.loadBooks();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, authState) {
        return BlocBuilder<BookCubit, BookState>(
          builder: (context, bookState) {
            return BlocBuilder<LoanCubit, LoanState>(
              builder: (context, loanState) {
                final user = authState.user;
                final activeMine = user == null
                    ? 0
                    : loanState.loans
                        .where((l) => l.userId == user.id && !l.isReturned)
                        .length;

                return Scaffold(
                  // Tambah buku hanya muncul setelah login pada tab Katalog
                  floatingActionButton:
                      (_tabIndex == 0 && authState.isLoggedIn)
                          ? FloatingActionButton.extended(
                              onPressed: _openAddBook,
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Tambah Buku'),
                            )
                          : null,
                  bottomNavigationBar: NavigationBar(
                    selectedIndex: _tabIndex,
                    onDestinationSelected: (idx) {
                      setState(() => _tabIndex = idx);
                      if (idx == 1 && authState.isLoggedIn) {
                        context.read<LoanCubit>().loadLoans();
                      }
                    },
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.menu_book_outlined),
                        selectedIcon: Icon(Icons.menu_book_rounded),
                        label: 'Katalog Buku',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.bookmark_border_rounded),
                        selectedIcon: Icon(Icons.bookmark_rounded),
                        label: 'Peminjaman',
                      ),
                    ],
                  ),
                  body: Column(
                    children: [
                      HomeHeader(
                        user: user,
                        isChecking: authState.isChecking,
                        totalBooks: bookState.books.length,
                        activeLoansCount: activeMine,
                        onLoginTap: _openLogin,
                        onProfileTap: () => _showProfile(user!),
                      ),
                      const SyncStatusBar(),
                      Expanded(
                        child: _tabIndex == 0
                            ? _buildBookList(bookState)
                            : _buildLoanList(loanState, user),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildBookList(BookState state) {
    final bookCubit = context.read<BookCubit>();

    if (state.isLoading && state.books.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorText != null && state.books.isEmpty) {
      return InfoView(
        icon: Icons.cloud_off_rounded,
        title: 'Oops, gagal terhubung',
        subtitle: state.errorText!,
        buttonText: 'Coba Lagi',
        onPressed: bookCubit.loadBooks,
      );
    }

    if (state.books.isEmpty) {
      return RefreshIndicator(
        onRefresh: bookCubit.loadBooks,
        child: ListView(
          children: const [
            SizedBox(height: 40),
            InfoView(
              icon: Icons.menu_book_outlined,
              title: 'Belum ada buku',
              subtitle: 'Tambahkan koleksi buku pertama di SiPustaka 📚',
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: bookCubit.loadBooks,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 100),
        itemCount: state.books.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return const Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: Text(
                'Katalog Buku Perpustakaan 📚',
                style: TextStyle(
                  fontSize: 17.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            );
          }

          final book = state.books[index - 1];
          return BookCard(
            book: book,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => BookDetailPage(book: book)),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLoanList(LoanState state, User? user) {
    if (user == null) {
      return InfoView(
        icon: Icons.lock_outline_rounded,
        title: 'Login Diperlukan',
        subtitle:
            'Silakan login untuk meminjam buku dan melihat daftar peminjaman Anda.',
        buttonText: 'Login Sekarang',
        onPressed: _openLogin,
      );
    }

    final loanCubit = context.read<LoanCubit>();

    if (state.isLoading && state.loans.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorText != null && state.loans.isEmpty) {
      return InfoView(
        icon: Icons.cloud_off_rounded,
        title: 'Oops, gagal memuat peminjaman',
        subtitle: state.errorText!,
        buttonText: 'Coba Lagi',
        onPressed: loanCubit.loadLoans,
      );
    }

    final filtered = _onlyMineLoans
        ? state.loans.where((l) => l.userId == user.id).toList()
        : state.loans;

    return RefreshIndicator(
      onRefresh: loanCubit.loadLoans,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        children: [
          Row(
            children: [
              FilterChip(
                label: const Text('Milik Saya'),
                selected: _onlyMineLoans,
                onSelected: (_) => setState(() => _onlyMineLoans = true),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Semua Peminjaman'),
                selected: !_onlyMineLoans,
                onSelected: (_) => setState(() => _onlyMineLoans = false),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 32),
              child: InfoView(
                icon: Icons.bookmark_border_rounded,
                title: 'Belum ada peminjaman',
                subtitle: 'Pilih buku di Katalog untuk mulai meminjam 📖',
              ),
            )
          else
            ...filtered.map(
              (loan) => LoanCard(
                loan: loan,
                isMine: loan.isMine(user.id),
                isSaving: state.isSaving,
                onReturn: () async {
                  final bookCubit = context.read<BookCubit>();
                  final ok = await loanCubit.returnLoan(loan.id);
                  if (ok) await bookCubit.loadBooks();
                },
                onDelete: () => _confirmDeleteLoan(loan),
              ),
            ),
        ],
      ),
    );
  }
}
