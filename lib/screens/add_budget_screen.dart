import 'package:material_ui/material_ui.dart';

import '../core/app_formatters.dart';
import '../core/currency_input_formatter.dart';
import '../data/budget_repository.dart';
import '../data/models/budget.dart';

class AddBudgetScreen extends StatefulWidget {
  const AddBudgetScreen({super.key, required this.repository, this.budget});

  final BudgetRepository repository;

  /// When set, the screen edits this period instead of creating a new one.
  final Budget? budget;

  @override
  State<AddBudgetScreen> createState() => _AddBudgetScreenState();
}

class _AddBudgetScreenState extends State<AddBudgetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _incomeController = TextEditingController();
  late DateTime _startDate;
  late DateTime _endDate;
  BudgetCarryOver? _carryOver;
  bool _isSaving = false;

  bool get _isEditing => widget.budget != null;

  @override
  void initState() {
    super.initState();
    final budget = widget.budget;
    if (budget != null) {
      _titleController.text = budget.title;
      _incomeController.text = CurrencyInputFormatter.formatInput(budget.income);
      _startDate = budget.startDate;
      _endDate = budget.endDate;
    } else {
      _startDate = DateTime.now();
      _endDate = DateTime.now().add(const Duration(days: 30));
      _loadCarryOver();
    }
  }

  Future<void> _loadCarryOver() async {
    try {
      final carryOver = await widget.repository.getCarryOver();
      if (!mounted) return;
      setState(() => _carryOver = carryOver);
    } catch (_) {
      // The form still works without the carry-over hint.
    }
  }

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
      final budget = Budget(
        id: widget.budget?.id,
        title: title,
        startDate: _startDate,
        endDate: _endDate,
        income: income,
        archived: widget.budget?.archived ?? false,
      );
      if (_isEditing) {
        await widget.repository.updateBudget(budget);
      } else {
        await widget.repository.createBudget(budget);
      }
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
        title: Text(
          _isEditing ? 'Edit Rekap' : 'Buat Rekap Baru',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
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
                          prefixText: 'Rp ',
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
                      if (_carryOver != null &&
                          _carryOver!.amount != 0) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer
                                .withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.sync_alt,
                                size: 18,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Sisa uang ${_carryOver!.fromTitle} '
                                  'sebesar '
                                  '${AppFormatters.rupiah(_carryOver!.amount)} '
                                  'otomatis ditambahkan ke pemasukan '
                                  'rekap baru. Rekap lama akan diarsipkan '
                                  'dan hanya bisa dilihat.',
                                  style: theme.textTheme.bodySmall
                                      ?.copyWith(fontSize: 12.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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
                label: Text(
                  _isEditing ? 'Simpan Perubahan' : 'Simpan Rekap',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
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
