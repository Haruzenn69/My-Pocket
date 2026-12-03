import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../core/app_formatters.dart';
import '../core/currency_input_formatter.dart';
import '../data/budget_repository.dart';
import '../data/models/budget.dart';
import '../data/models/expense.dart';
import '../widgets/confirm_dialog.dart';

class BudgetDetailScreen extends StatefulWidget {
  const BudgetDetailScreen({
    super.key,
    required this.repository,
    required this.budgetId,
  });

  final BudgetRepository repository;
  final int budgetId;

  @override
  State<BudgetDetailScreen> createState() => _BudgetDetailScreenState();
}

class _BudgetDetailScreenState extends State<BudgetDetailScreen> {
  Budget? _budget;
  List<Expense> _expenses = const [];
  bool _isLoading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final budget = await widget.repository.getBudget(widget.budgetId);
      final expenses = await widget.repository.getExpenses(widget.budgetId);
      if (!mounted) return;
      setState(() {
        _budget = budget;
        _expenses = expenses;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _isLoading = false;
      });
    }
  }

  double get _totalExpense =>
      _expenses.fold(0, (sum, expense) => sum + expense.amount);

  Expense? get _highestExpense {
    if (_expenses.isEmpty) return null;
    return _expenses.reduce((a, b) => a.amount >= b.amount ? a : b);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showAddExpenseDialog() async {
    final nameController = TextEditingController();
    final amountController = TextEditingController();
    DateTime expenseDate = DateTime.now();

    final added = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            final dialogTheme = Theme.of(dialogContext);
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: dialogTheme.colorScheme.primary.withValues(
                        alpha: 0.15,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.receipt_long,
                      color: dialogTheme.colorScheme.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Tambah Pengeluaran',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 6),
                    TextField(
                      controller: nameController,
                      style: const TextStyle(fontSize: 15),
                      decoration: const InputDecoration(
                        labelText: 'Nama Pengeluaran',
                        hintText: 'Cth: Membeli sembako',
                        prefixIcon: Icon(
                          Icons.shopping_cart_outlined,
                          size: 22,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: amountController,
                      style: const TextStyle(fontSize: 15),
                      keyboardType: TextInputType.number,
                      inputFormatters: [CurrencyInputFormatter()],
                      decoration: const InputDecoration(
                        labelText: 'Nominal',
                        hintText: 'Cth: Rp50.000',
                        prefixIcon: Icon(Icons.payments_outlined, size: 22),
                      ),
                    ),
                    const SizedBox(height: 14),
                    ListTile(
                      shape: RoundedRectangleBorder(
                        side: BorderSide(
                          color: dialogTheme.colorScheme.outline.withValues(
                            alpha: 0.5,
                          ),
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      leading: Icon(
                        Icons.calendar_today,
                        color: dialogTheme.colorScheme.primary,
                        size: 20,
                      ),
                      title: const Text(
                        'Tanggal',
                        style: TextStyle(fontSize: 13),
                      ),
                      subtitle: Text(
                        AppFormatters.shortDate(expenseDate),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: dialogContext,
                          initialDate: expenseDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setDialogState(() => expenseDate = picked);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Batal', style: TextStyle(fontSize: 15)),
                ),
                FilledButton(
                  onPressed: () async {
                    final name = nameController.text.trim();
                    final amount = CurrencyInputFormatter.parse(
                      amountController.text,
                    );
                    if (name.isEmpty || amount <= 0) {
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Nama dan nominal pengeluaran wajib diisi.',
                          ),
                        ),
                      );
                      return;
                    }

                    try {
                      await widget.repository.createExpense(
                        Expense(
                          budgetId: widget.budgetId,
                          name: name,
                          amount: amount,
                          date: expenseDate,
                        ),
                      );
                      if (!dialogContext.mounted) return;
                      Navigator.pop(dialogContext, true);
                    } catch (error) {
                      if (!dialogContext.mounted) return;
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        SnackBar(content: Text('Gagal menyimpan: $error')),
                      );
                    }
                  },
                  child: const Text('Simpan', style: TextStyle(fontSize: 15)),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    amountController.dispose();

    if (added == true) {
      await _loadData();
    }
  }

  Future<void> _deleteExpense(Expense expense) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Hapus pengeluaran?',
      message: '"${expense.name}" akan dihapus secara permanen.',
    );
    if (!confirmed) return;

    try {
      await widget.repository.deleteExpense(expense.id!);
      await _loadData();
    } catch (error) {
      _showMessage('Gagal menghapus pengeluaran: $error');
    }
  }

  Future<void> _exportPdf() async {
    final budget = _budget;
    if (budget == null) return;

    final pdf = pw.Document();
    final totalExpense = _totalExpense;
    final remaining = budget.income - totalExpense;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Text(
            'Rekap Keuangan: ${budget.title}',
            style: pw.TextStyle(
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            'Periode: ${AppFormatters.shortDate(budget.startDate)} s/d '
            '${AppFormatters.shortDate(budget.endDate)}',
          ),
          pw.SizedBox(height: 12),
          pw.Text('Pemasukan: ${AppFormatters.rupiah(budget.income)}'),
          pw.Text(
            'Total Pengeluaran: ${AppFormatters.rupiah(totalExpense)}',
          ),
          pw.Text(
            'Sisa Uang: ${AppFormatters.rupiah(remaining)}',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'Daftar Pengeluaran',
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          if (_expenses.isEmpty)
            pw.Text('Belum ada pengeluaran.')
          else
            pw.TableHelper.fromTextArray(
              context: context,
              headers: ['No', 'Tanggal', 'Nama Pengeluaran', 'Nominal'],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              data: List<List<String>>.generate(_expenses.length, (index) {
                final expense = _expenses[index];
                return [
                  '${index + 1}',
                  AppFormatters.shortDate(expense.date),
                  expense.name,
                  AppFormatters.rupiah(expense.amount),
                ];
              }),
            ),
        ],
      ),
    );

    try {
      await Printing.layoutPdf(
        onLayout: (format) async => pdf.save(),
      );
    } catch (error) {
      _showMessage('Gagal mengekspor PDF: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Rekap')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Rekap')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 56),
                const SizedBox(height: 12),
                Text('Gagal memuat data: $_error', textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _loadData,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final budget = _budget;
    if (budget == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Rekap')),
        body: const Center(child: Text('Data tidak ditemukan')),
      );
    }

    final theme = Theme.of(context);
    final totalExpense = _totalExpense;
    final remaining = budget.income - totalExpense;
    final spentPercent = budget.income > 0
        ? (totalExpense / budget.income).clamp(0.0, 1.0)
        : 0.0;
    final highestExpense = _highestExpense;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          budget.title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        backgroundColor: theme.scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: _exportPdf,
            tooltip: 'Ekspor PDF',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_month,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Periode: '
                            '${AppFormatters.shortDate(budget.startDate)} s/d '
                            '${AppFormatters.shortDate(budget.endDate)}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Sisa Uang',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          AppFormatters.rupiah(remaining),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: remaining >= 0
                                ? theme.colorScheme.primary
                                : Colors.redAccent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: spentPercent,
                        minHeight: 10,
                        backgroundColor:
                            theme.colorScheme.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          spentPercent > 0.8
                              ? Colors.redAccent
                              : theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Pemasukan: '
                          '${AppFormatters.rupiah(budget.income)}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          'Keluar: ${AppFormatters.rupiah(totalExpense)}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.redAccent,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    if (highestExpense != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '💡 Pengeluaran Terbesar: '
                          '${highestExpense.name} '
                          '(${AppFormatters.rupiah(highestExpense.amount)})',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Daftar Pengeluaran',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  '${_expenses.length} item',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _expenses.isEmpty
                ? Center(
                    child: Text(
                      'Belum ada pengeluaran.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: 14,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _expenses.length,
                    itemBuilder: (context, index) {
                      final expense = _expenses[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          title: Text(
                            expense.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          subtitle: Text(
                            AppFormatters.shortDate(expense.date),
                            style: TextStyle(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                AppFormatters.rupiah(expense.amount),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.redAccent,
                                  fontSize: 14,
                                ),
                              ),
                              IconButton(
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                tooltip: 'Hapus pengeluaran',
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 20,
                                  color: Colors.grey,
                                ),
                                onPressed: () => _deleteExpense(expense),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddExpenseDialog,
        label: const Text(
          'Tambah Pengeluaran',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        icon: const Icon(Icons.add, size: 22),
      ),
    );
  }
}
