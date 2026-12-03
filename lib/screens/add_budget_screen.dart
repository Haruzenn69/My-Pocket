import 'package:flutter/material.dart';

import '../core/app_formatters.dart';
import '../core/currency_input_formatter.dart';
import '../data/budget_repository.dart';
import '../data/models/budget.dart';

class AddBudgetScreen extends StatefulWidget {
  const AddBudgetScreen({super.key, required this.repository});

  final BudgetRepository repository;

  @override
  State<AddBudgetScreen> createState() => _AddBudgetScreenState();
}

class _AddBudgetScreenState extends State<AddBudgetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _incomeController = TextEditingController();
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 30));
  bool _isSaving = false;

  @override
  void dispose() {
    _titleController.dispose();
    _incomeController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context, bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? _startDate : _endDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;

    setState(() {
      if (isStart) {
        _startDate = picked;
        if (_endDate.isBefore(_startDate)) {
          _endDate = _startDate;
        }
      } else {
        _endDate = picked;
      }
    });
  }

  Future<void> _saveBudget() async {
    if (!_formKey.currentState!.validate()) return;

    if (_endDate.isBefore(_startDate)) {
      _showError('Tanggal selesai tidak boleh sebelum tanggal mulai.');
      return;
    }

    setState(() => _isSaving = true);

    final title = _titleController.text.trim().isEmpty
        ? AppFormatters.dateRange(_startDate, _endDate)
        : _titleController.text.trim();
    final income = CurrencyInputFormatter.parse(_incomeController.text);

    try {
      await widget.repository.createBudget(
        Budget(
          title: title,
          startDate: _startDate,
          endDate: _endDate,
          income: income,
        ),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showError('Gagal menyimpan rekap: $error');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Buat Rekap Baru',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: theme.scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Informasi Utama',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _titleController,
                        style: const TextStyle(fontSize: 15),
                        decoration: const InputDecoration(
                          labelText: 'Nama Rekap (Opsional)',
                          hintText: 'Cth: Oktober - November',
                          prefixIcon: Icon(Icons.label_outline, size: 22),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _incomeController,
                        style: const TextStyle(fontSize: 15),
                        keyboardType: TextInputType.number,
                        inputFormatters: [CurrencyInputFormatter()],
                        decoration: const InputDecoration(
                          labelText: 'Total Pemasukan',
                          prefixIcon: Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 22,
                          ),
                        ),
                        validator: (value) {
                          final amount = CurrencyInputFormatter.parse(
                            value ?? '',
                          );
                          return amount <= 0 ? 'Masukkan nominal valid' : null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Periode Rekap',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Tanggal Mulai',
                          style: TextStyle(fontSize: 14),
                        ),
                        subtitle: Text(
                          AppFormatters.longDate(_startDate),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                            fontSize: 14,
                          ),
                        ),
                        trailing: const Icon(Icons.calendar_today, size: 18),
                        onTap: () => _selectDate(context, true),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Tanggal Selesai',
                          style: TextStyle(fontSize: 14),
                        ),
                        subtitle: Text(
                          AppFormatters.longDate(_endDate),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: _endDate.isBefore(_startDate)
                                ? theme.colorScheme.error
                                : theme.colorScheme.primary,
                            fontSize: 14,
                          ),
                        ),
                        trailing: const Icon(Icons.calendar_today, size: 18),
                        onTap: () => _selectDate(context, false),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _isSaving ? null : _saveBudget,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check, size: 20),
                label: const Text(
                  'Simpan Rekap',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
