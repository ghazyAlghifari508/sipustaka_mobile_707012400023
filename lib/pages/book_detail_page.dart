import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/app_theme.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/book_cubit.dart';
import '../cubits/book_state.dart';
import '../cubits/loan_cubit.dart';
import '../models/book.dart';
import '../utils/helpers.dart';
import '../widgets/gradient_button.dart';
import 'book_form_page.dart';
import 'login_page.dart';

class BookDetailPage extends StatelessWidget {
  final Book book;

  const BookDetailPage({super.key, required this.book});

  Future<void> _confirmDelete(BuildContext context, Book current) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: const Icon(
          Icons.delete_forever_rounded,
          color: AppColors.danger,
          size: 48,
        ),
        title: const Text('Hapus Buku?'),
        content: Text(
          '"${current.judul}" akan dihapus permanen.',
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

    if (yakin != true || !context.mounted) return;

    final success = await context.read<BookCubit>().deleteBook(current.id);
    if (success && context.mounted) Navigator.pop(context);
  }

  Future<void> _showBorrowSheet(BuildContext context, Book current) async {
    final pinjamCtrl = TextEditingController(text: formatDateIso(DateTime.now()));
    final kembaliCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            16,
            24,
            MediaQuery.of(sheetContext).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Pinjam Buku',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    current.judul,
                    style: const TextStyle(color: AppColors.textGrey),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: pinjamCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Tanggal Pinjam (YYYY-MM-DD)',
                      prefixIcon: Icon(Icons.date_range_rounded),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: kembaliCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Rencana Kembali (opsional, YYYY-MM-DD)',
                      prefixIcon: Icon(Icons.event_available_rounded),
                    ),
                  ),
                  const SizedBox(height: 20),
                  GradientButton(
                    text: 'Konfirmasi Pinjam',
                    icon: Icons.bookmark_add_rounded,
                    onPressed: () {
                      if (!formKey.currentState!.validate()) return;
                      Navigator.pop(sheetContext, true);
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    final bookCubit = context.read<BookCubit>();
    final success = await context.read<LoanCubit>().createLoan(
          bookId: current.id,
          tanggalPinjam: pinjamCtrl.text.trim(),
          tanggalKembali: kembaliCtrl.text.trim(),
        );
    if (success) {
      await bookCubit.loadBooks();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = context.watch<AuthCubit>().state.isLoggedIn;

    return BlocBuilder<BookCubit, BookState>(
      builder: (context, state) {
        final current = state.books.firstWhere(
          (b) => b.id == book.id,
          orElse: () => book,
        );

        return Scaffold(
          body: Column(
            children: [
              _buildHeader(context, current, isLoggedIn),
              if (state.isSaving) const LinearProgressIndicator(),
              Expanded(child: _buildContent(context, current)),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: GradientButton(
                text: !isLoggedIn
                    ? 'Login untuk Meminjam'
                    : (current.stok > 0 ? 'Pinjam Buku Ini' : 'Stok Habis'),
                icon: !isLoggedIn
                    ? Icons.login_rounded
                    : Icons.bookmark_add_rounded,
                onPressed: !isLoggedIn
                    ? () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const LoginPage()),
                        )
                    : (current.stok > 0
                        ? () => _showBorrowSheet(context, current)
                        : null),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, Book current, bool isLoggedIn) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(12, topPadding + 8, 12, 24),
      decoration: const BoxDecoration(
        gradient: AppColors.mainGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _CircleButton(
                icon: Icons.arrow_back_rounded,
                onTap: () => Navigator.pop(context),
              ),
              const Spacer(),
              // Tambah, ubah, dan hapus buku hanya muncul setelah login
              if (isLoggedIn) ...[
                _CircleButton(
                  icon: Icons.edit_rounded,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BookFormPage(book: current),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _CircleButton(
                  icon: Icons.delete_rounded,
                  onTap: () => _confirmDelete(context, current),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _HeaderChip(text: 'Buku #${current.id}'),
                    _HeaderChip(
                      text: current.stok > 0
                          ? 'Stok: ${current.stok}'
                          : 'Stok Habis',
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  current.judul,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Oleh ${current.penulis}',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context, Book current) {
    return RefreshIndicator(
      onRefresh: () => context.read<BookCubit>().loadBookDetail(current.id),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Kartu sampul buku (GET /api/books/{id}/cover)
          if (current.hasCover)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.image_rounded, color: AppColors.primary),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Sampul Buku',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => openUrl(current.coverUrl!),
                        icon: const Icon(Icons.open_in_new_rounded, size: 16),
                        label: const Text('Buka'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () => openUrl(current.coverUrl!),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.network(
                        current.imageUrl,
                        height: 240,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return const SizedBox(
                            height: 240,
                            child: Center(child: CircularProgressIndicator()),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox(
                          height: 140,
                          child: Center(
                            child: Icon(
                              Icons.broken_image_rounded,
                              size: 48,
                              color: AppColors.textGrey,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (current.coverName != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      current.coverName!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGrey,
                      ),
                    ),
                  ],
                ],
              ),
            ),

          // Kartu informasi buku
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: AppColors.primary),
                    SizedBox(width: 8),
                    Text(
                      'Informasi Buku',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                _InfoRow(label: 'Penulis', value: current.penulis),
                _InfoRow(label: 'Penerbit', value: current.penerbit),
                _InfoRow(
                  label: 'Tahun Terbit',
                  value: '${current.tahunTerbit}',
                ),
                _InfoRow(label: 'Stok Tersedia', value: '${current.stok} eks.'),
                if (current.uploaderName != null)
                  _InfoRow(label: 'Diinput oleh', value: current.uploaderName!),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'Terakhir diperbarui: ${formatTanggal(current.updatedAt)}',
              style: const TextStyle(color: AppColors.textGrey, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textGrey, fontSize: 13.5),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.2),
      shape: const CircleBorder(),
      child: IconButton(
        icon: Icon(icon, color: Colors.white),
        onPressed: onTap,
      ),
    );
  }
}

class _HeaderChip extends StatelessWidget {
  final String text;

  const _HeaderChip({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
