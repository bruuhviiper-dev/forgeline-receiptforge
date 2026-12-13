import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/common/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/receipt.dart';
import '../../data/repositories/receipt_repository.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _repo = ReceiptRepository();
  List<Receipt> _receipts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    _receipts = await _repo.getAll();
    setState(() => _loading = false);
  }

  Future<void> _delete(Receipt r) async {
    await _repo.delete(r.id);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final totalStr = _receipts.isNotEmpty
        ? NumberFormat.currency(symbol: '\$').format(_receipts.fold(0.0, (s, r) => s + r.amount))
        : null;

    return Scaffold(
      appBar: AppBar(
        title: Text('ReceiptForge', style: GoogleFonts.inter(fontWeight: FontWeight.w700)),
        actions: [
          TextButton(
            onPressed: () => context.push('/paywall'),
            child: Text(appState.isPro ? 'Pro ✓' : 'Pro', style: TextStyle(color: AppColors.accent)),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _receipts.isEmpty
              ? _EmptyState(onScan: () => _openScanner(context, appState))
              : CustomScrollView(
                  slivers: [
                    if (totalStr != null)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                          child: _SummaryCard(total: totalStr, count: _receipts.length),
                        ),
                      ),
                    SliverPadding(
                      padding: const EdgeInsets.all(16),
                      sliver: SliverList.builder(
                        itemCount: _receipts.length,
                        itemBuilder: (_, i) => _ReceiptTile(
                          receipt: _receipts[i],
                          onDelete: () => _delete(_receipts[i]),
                          onTap: () => context.push('/receipt/${_receipts[i].id}', extra: _receipts[i]),
                        ),
                      ),
                    ),
                    const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
                  ],
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openScanner(context, appState),
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        icon: const Icon(LucideIcons.scanLine),
        label: Text(
          appState.canScan
              ? (appState.isPro ? 'Scan Receipt' : 'Scan (${appState.scansLeft} left)')
              : 'Scan (0 left)',
          style: GoogleFonts.inter(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  void _openScanner(BuildContext context, AppState appState) {
    if (!appState.canScan) {
      context.push('/paywall');
      return;
    }
    context.push('/scanner');
  }
}

class _SummaryCard extends StatelessWidget {
  final String total;
  final int count;
  const _SummaryCard({required this.total, required this.count});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [AppColors.accent, AppColors.accentDark]),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(children: [
      const Icon(LucideIcons.wallet, color: Colors.white, size: 32),
      const SizedBox(width: 16),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Total Spent', style: GoogleFonts.inter(color: Colors.white70, fontSize: 13)),
        Text(total, style: GoogleFonts.inter(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700)),
        Text('$count receipt${count == 1 ? '' : 's'}', style: GoogleFonts.inter(color: Colors.white70, fontSize: 13)),
      ]),
    ]),
  );
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onScan;
  const _EmptyState({required this.onScan});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 96, height: 96,
          decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.1), shape: BoxShape.circle),
          child: const Icon(LucideIcons.receiptText, size: 48, color: AppColors.accent),
        ),
        const SizedBox(height: 24),
        Text('No receipts yet', style: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text('Tap the button below to scan your first receipt.', style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 15), textAlign: TextAlign.center),
        const SizedBox(height: 32),
        FilledButton.icon(
          onPressed: onScan,
          icon: const Icon(LucideIcons.scanLine),
          label: const Text('Scan a Receipt'),
        ),
      ]),
    ),
  );
}

class _ReceiptTile extends StatelessWidget {
  final Receipt receipt;
  final VoidCallback onDelete;
  final VoidCallback onTap;
  const _ReceiptTile({required this.receipt, required this.onDelete, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('MMM d, yyyy');
    return Dismissible(
      key: Key(receipt.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(16)),
        child: const Icon(LucideIcons.trash2, color: Colors.white),
      ),
      onDismissed: (_) => onDelete(),
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          onTap: onTap,
          leading: Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
            child: const Icon(LucideIcons.receipt, color: AppColors.accent),
          ),
          title: Text(receipt.merchant, style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
          subtitle: Text('${receipt.category} · ${fmt.format(receipt.date)}', style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary)),
          trailing: Text(
            NumberFormat.currency(symbol: '\$').format(receipt.amount),
            style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: AppColors.accent),
          ),
        ),
      ),
    );
  }
}
