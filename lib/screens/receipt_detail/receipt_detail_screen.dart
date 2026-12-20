import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/receipt.dart';
import '../../data/repositories/receipt_repository.dart';

class ReceiptDetailScreen extends StatefulWidget {
  final Receipt receipt;
  const ReceiptDetailScreen({super.key, required this.receipt});
  @override
  State<ReceiptDetailScreen> createState() => _ReceiptDetailScreenState();
}

class _ReceiptDetailScreenState extends State<ReceiptDetailScreen> {
  late Receipt _receipt;
  final _repo = ReceiptRepository();
  final _merchantCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String _category = 'Other';

  @override
  void initState() {
    super.initState();
    _receipt = widget.receipt;
    _merchantCtrl.text = _receipt.merchant;
    _amountCtrl.text = _receipt.amount.toStringAsFixed(2);
    _notesCtrl.text = _receipt.notes ?? '';
    _category = _receipt.category;
  }

  @override
  void dispose() {
    _merchantCtrl.dispose();
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final updated = _receipt.copyWith(
      merchant: _merchantCtrl.text.trim().isEmpty ? 'Unknown' : _merchantCtrl.text.trim(),
      amount: double.tryParse(_amountCtrl.text) ?? _receipt.amount,
      category: _category,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    );
    await _repo.update(updated);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved')));
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Receipt Details'),
        actions: [
          TextButton(onPressed: _save, child: const Text('Save')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _Label('Merchant'),
                TextField(
                  controller: _merchantCtrl,
                  decoration: const InputDecoration(hintText: 'Merchant name'),
                ),
                const SizedBox(height: 16),
                _Label('Amount (${_receipt.currency})'),
                TextField(
                  controller: _amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(prefixText: '${_receipt.currency} ', hintText: '0.00'),
                ),
                const SizedBox(height: 16),
                _Label('Date'),
                Text(DateFormat('MMMM d, yyyy').format(_receipt.date), style: GoogleFonts.inter(fontSize: 15)),
                const SizedBox(height: 16),
                _Label('Category'),
                DropdownButton<String>(
                  value: _category,
                  isExpanded: true,
                  underline: const SizedBox(),
                  items: Receipt.categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) { if (v != null) setState(() => _category = v); },
                ),
                const SizedBox(height: 16),
                _Label('Notes (optional)'),
                TextField(
                  controller: _notesCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(hintText: 'Add notes…'),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _save,
              icon: const Icon(LucideIcons.check),
              label: const Text('Save Receipt'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(text, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
  );
}
