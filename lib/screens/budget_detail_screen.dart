import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../core/app_formatters.dart';
import '../core/currency_input_formatter.dart';
import '../data/budget_repository.dart';
import '../data/models/budget.dart';
import '../data/models/expense.dart';
import '../widgets/confirm_dialog.dart';
import 'add_budget_screen.dart';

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

  int get _totalExpense =>
      _expenses.fold(0, (sum, expense) => sum + expense.amount);

  Expense? get _highestExpense {
    if (_expenses.isEmpty) return null;
    return _expenses.reduce((a, b) => a.amount >= b.amount ? a : b);
  }

  bool get _isArchived => _budget?.archived ?? false;

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _editBudget() async {
    final budget = _budget;
    if (budget == null) return;
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => AddBudgetScreen(
          repository: widget.repository,
          budget: budget,
        ),
      ),
    );
    if (saved == true) {
      await _loadData();
    }
  }

  Future<void> _showAddExpenseDialog() async {
    final added = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _ExpenseDialog(
        repository: widget.repository,
        budgetId: widget.budgetId,
      ),
    );
    if (added == true) {
      await _loadData();
    }
  }

  Future<void> _showAddIncomeDialog() async {
    final added = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _IncomeDialog(
        repository: widget.repository,
        budgetId: widget.budgetId,
      ),
    );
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
    final exportedAt = DateTime.now();

    // Kelompokkan pengeluaran dengan nama yang sama (trim + case-insensitive)
    // agar nominalnya ditotal di PDF; daftar di aplikasi tetap per entri.
    final groupedRows = () {
      final grouped = <String, List<Expense>>{};
      for (final expense in _expenses) {
        grouped
            .putIfAbsent(
              expense.name.trim().toLowerCase(),
              () => <Expense>[],
            )
            .add(expense);
      }
      return grouped.entries.map((entry) {
        final items = entry.value;
        final total = items.fold<int>(
          0,
          (sum, expense) => sum + expense.amount,
        );
        final dates = items.map((expense) => expense.date).toSet().toList()
          ..sort();
        return (name: items.first.name.trim(), total: total, dates: dates);
      }).toList();
    }();

    final pagePink = PdfColor.fromHex('#FCE8EC');
    final darkPink = PdfColor.fromHex('#AD1457');
    final rose = PdfColor.fromHex('#F06292');
    final cocoa = PdfColor.fromHex('#4A3A33');
    final muted = PdfColor.fromHex('#806B60');
    final borderPink = PdfColor.fromHex('#F8BBD0');
    final cardSurface = PdfColor.fromHex('#FFFFFF');
    final cardPink = PdfColor.fromHex('#F8BBD0');
    final cardYellow = PdfColor.fromHex('#FFF9C4');
    final cardBlue = PdfColor.fromHex('#BBDEFB');
    final cardGreen = PdfColor.fromHex('#C8E6C9');
    final danger = PdfColor.fromHex('#BD403B');
    final lightRow = PdfColor.fromHex('#FCE4EC');

    pw.Widget summaryCard(
      String label,
      String value,
      PdfColor fill,
      PdfColor accent,
    ) {
      return pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            color: fill,
            borderRadius: pw.BorderRadius.circular(12),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                label,
                style: pw.TextStyle(
                  fontSize: 9,
                  color: darkPink,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                value,
                style: pw.TextStyle(
                  fontSize: 12,
                  color: accent,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      );
    }

    pdf.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          buildBackground: (context) => pw.FullPage(
            ignoreMargins: true,
            child: pw.Container(color: pagePink),
          ),
        ),
        footer: (context) => pw.Center(
          child: pw.Padding(
            padding: const pw.EdgeInsets.only(top: 8),
            child: pw.Text(
              'Halaman ${context.pageNumber} dari ${context.pagesCount}',
              style: pw.TextStyle(fontSize: 8, color: muted),
            ),
          ),
        ),
        build: (context) => [
          pw.Center(
            child: pw.Text(
              'REKAP KEUANGAN',
              style: pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
                color: darkPink,
                letterSpacing: 1.2,
              ),
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Center(
            child: pw.Text(
              'BULAN INI - ${budget.title}',
              style: pw.TextStyle(
                fontSize: 10,
                color: darkPink,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Center(
            child: pw.Text(
              'Periode: ${AppFormatters.shortDate(budget.startDate)} s/d ${AppFormatters.shortDate(budget.endDate)}',
              style: pw.TextStyle(fontSize: 9, color: muted),
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Row(
            children: [
              summaryCard(
                'Pemasukan',
                AppFormatters.rupiah(budget.income),
                cardPink,
                darkPink,
              ),
              pw.SizedBox(width: 8),
              summaryCard(
                'Total Pengeluaran',
                AppFormatters.rupiah(totalExpense),
                cardYellow,
                rose,
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            children: [
              summaryCard(
                'Sisa Uang',
                AppFormatters.rupiah(remaining),
                cardBlue,
                remaining >= 0 ? darkPink : danger,
              ),
              pw.SizedBox(width: 8),
              summaryCard(
                'Jumlah Item',
                '${_expenses.length} item',
                cardGreen,
                cocoa,
              ),
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: cardSurface,
              borderRadius: pw.BorderRadius.circular(14),
              border: pw.Border.all(color: borderPink, width: 1),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Center(
                  child: pw.Text(
                    'DAFTAR PENGELUARAN',
                    style: pw.TextStyle(
                      fontSize: 13,
                      fontWeight: pw.FontWeight.bold,
                      color: darkPink,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                pw.SizedBox(height: 8),
                if (_expenses.isEmpty)
                  pw.Text(
                    'Belum ada pengeluaran.',
                    style: pw.TextStyle(color: muted),
                  )
                else
                  pw.TableHelper.fromTextArray(
                    context: context,
                    headers: ['No', 'Tanggal', 'Nama Pengeluaran', 'Nominal'],
                    headerStyle: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                      fontSize: 10,
                    ),
                    headerDecoration: pw.BoxDecoration(color: rose),
                    headerPadding: const pw.EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 6,
                    ),
                    headerAlignments: {
                      0: pw.Alignment.center,
                      3: pw.Alignment.centerRight,
                    },
                    cellStyle: pw.TextStyle(fontSize: 9, color: cocoa),
                    oddCellStyle: pw.TextStyle(fontSize: 9, color: cocoa),
                    oddRowDecoration: pw.BoxDecoration(color: lightRow),
                    rowDecoration: pw.BoxDecoration(color: cardSurface),
                    cellPadding: const pw.EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    cellAlignments: {
                      0: pw.Alignment.center,
                      3: pw.Alignment.centerRight,
                    },
                    border: pw.TableBorder(
                      horizontalInside: pw.BorderSide(
                        color: borderPink,
                        width: 0.5,
                      ),
                      bottom: pw.BorderSide(color: borderPink, width: 0.8),
                      top: pw.BorderSide(color: borderPink, width: 0.8),
                    ),
                    columnWidths: {
                      0: const pw.FixedColumnWidth(34),
                      1: const pw.FlexColumnWidth(1.5),
                      2: const pw.FlexColumnWidth(2.4),
                      3: const pw.FixedColumnWidth(90),
                    },
                    data: List<List<String>>.generate(
                      groupedRows.length,
                      (index) {
                        final row = groupedRows[index];
                        final dateText = row.dates
                            .map(AppFormatters.shortDate)
                            .join(', ');
                        return [
                          '${index + 1}',
                          dateText,
                          row.name,
                          AppFormatters.rupiah(row.total),
                        ];
                      },
                    ),
                  ),
              ],
            ),
          ),
          pw.SizedBox(height: 14),
          if (_expenses.isNotEmpty) ...[
            pw.Center(
              child: pw.Text(
                'Total: ${AppFormatters.rupiah(totalExpense)} - Sisa: ${AppFormatters.rupiah(remaining)}',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: darkPink,
                ),
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Center(
              child: pw.Text(
                'Pengeluaran bernama sama digabung di PDF',
                style: pw.TextStyle(fontSize: 8, color: muted),
              ),
            ),
            pw.SizedBox(height: 4),
          ],
          pw.Center(
            child: pw.Text(
              'Diekspor dari My Pocket - ${AppFormatters.shortDate(exportedAt)}',
              style: pw.TextStyle(fontSize: 8, color: muted),
            ),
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

    // The bar starts full and shrinks as the money is spent.
    final remainingPercent = budget.income > 0
        ? (remaining / budget.income).clamp(0.0, 1.0)
        : 0.0;
    final isLow = remainingPercent <= 0.2;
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
          if (!_isArchived)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: _editBudget,
              tooltip: 'Edit rekap',
            ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: _exportPdf,
            tooltip: 'Ekspor PDF',
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
          if (_isArchived)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Rekap arsip — hanya bisa dilihat.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 12.5,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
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
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Sisa Uang',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppFormatters.rupiah(remaining),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 32,
                        letterSpacing: -0.8,
                        color: remaining >= 0
                            ? theme.colorScheme.primary
                            : theme.colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(100),
                      child: LinearProgressIndicator(
                        value: remainingPercent,
                        minHeight: 12,
                        backgroundColor:
                            theme.colorScheme.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isLow
                              ? theme.colorScheme.error
                              : theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${(remainingPercent * 100).round()}% sisa dari '
                      'pemasukan',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _AmountPill(
                            label: 'Pemasukan',
                            amount: budget.income,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _AmountPill(
                            label: 'Keluar',
                            amount: totalExpense,
                            color: theme.colorScheme.error,
                          ),
                        ),
                      ],
                    ),
                    if (!_isArchived) ...[
                      const SizedBox(height: 16),
                      FilledButton.tonalIcon(
                        onPressed: _showAddIncomeDialog,
                        icon: const Icon(Icons.add, size: 20),
                        label: const Text('Tambah Pemasukan'),
                      ),
                    ],
                    if (highestExpense != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(16),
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
          _expenses.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: Text(
                      'Belum ada pengeluaran.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontSize: 14,
                      ),
                    ),
                  ),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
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
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.error,
                                  fontSize: 14,
                                ),
                              ),
                              if (!_isArchived)
                                IconButton(
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  tooltip: 'Hapus pengeluaran',
                                  icon: Icon(
                                    Icons.delete_outline,
                                    size: 20,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                  onPressed: () => _deleteExpense(expense),
                                ),
                            ],
                          ),
                        ),
                      );
                                        },
                  ),
          const SizedBox(height: 88),
        ],
      ),
      ),

      floatingActionButton: _isArchived
          ? null
          : FloatingActionButton.extended(
              heroTag: 'add_expense',
              onPressed: _showAddExpenseDialog,
              label: const Text('Tambah Pengeluaran'),
              icon: const Icon(Icons.add, size: 22),
            ),
    );
  }
}

/// Dialog for adding an expense. It owns its controllers so they live for as
/// long as the route does (disposing them while the route closes crashes).
class _ExpenseDialog extends StatefulWidget {
  const _ExpenseDialog({
    required this.repository,
    required this.budgetId,
  });

  final BudgetRepository repository;
  final int budgetId;

  @override
  State<_ExpenseDialog> createState() => _ExpenseDialogState();
}

class _ExpenseDialogState extends State<_ExpenseDialog> {
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  DateTime _expenseDate = DateTime.now();
  String? _errorMessage;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expenseDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _expenseDate = picked);
    }
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final amount = CurrencyInputFormatter.parse(_amountController.text);
    if (name.isEmpty || amount <= 0) {
      setState(() {
        _errorMessage = 'Nama dan nominal pengeluaran wajib diisi.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await widget.repository.createExpense(
        Expense(
          budgetId: widget.budgetId,
          name: name,
          amount: amount,
          date: _expenseDate,
        ),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = 'Gagal menyimpan: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.receipt_long,
              color: theme.colorScheme.primary,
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
              controller: _nameController,
              style: const TextStyle(fontSize: 15),
              decoration: const InputDecoration(
                labelText: 'Nama Pengeluaran',
                hintText: 'Cth: Membeli sembako',
                prefixIcon: Icon(Icons.shopping_cart_outlined, size: 22),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _amountController,
              style: const TextStyle(fontSize: 15),
              keyboardType: TextInputType.number,
              inputFormatters: [CurrencyInputFormatter()],
              decoration: const InputDecoration(
                labelText: 'Nominal',
                hintText: 'Cth: 50.000',
                prefixText: 'Rp ',
                prefixIcon: Icon(Icons.payments_outlined, size: 22),
              ),
            ),
            const SizedBox(height: 14),
            ListTile(
              shape: RoundedRectangleBorder(
                side: BorderSide(
                  color: theme.colorScheme.outline.withValues(alpha: 0.5),
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              leading: Icon(
                Icons.calendar_today,
                color: theme.colorScheme.primary,
                size: 20,
              ),
              title: const Text('Tanggal', style: TextStyle(fontSize: 13)),
              subtitle: Text(
                AppFormatters.shortDate(_expenseDate),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              onTap: _pickDate,
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorMessage!,
                style: TextStyle(
                  color: theme.colorScheme.error,
                  fontSize: 12.5,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context, false),
          child: const Text('Batal', style: TextStyle(fontSize: 15)),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Simpan', style: TextStyle(fontSize: 15)),
        ),
      ],
    );
  }
}

/// Dialog for topping up the period's income.
class _IncomeDialog extends StatefulWidget {
  const _IncomeDialog({
    required this.repository,
    required this.budgetId,
  });

  final BudgetRepository repository;
  final int budgetId;

  @override
  State<_IncomeDialog> createState() => _IncomeDialogState();
}

class _IncomeDialogState extends State<_IncomeDialog> {
  final _amountController = TextEditingController();
  String? _errorMessage;
  bool _isSaving = false;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final amount = CurrencyInputFormatter.parse(_amountController.text);
    if (amount <= 0) {
      setState(() => _errorMessage = 'Masukkan nominal pemasukan.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await widget.repository.addIncome(widget.budgetId, amount);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = 'Gagal menyimpan: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.add_circle_outline,
              color: theme.colorScheme.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            'Tambah Pemasukan',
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
              controller: _amountController,
              style: const TextStyle(fontSize: 15),
              keyboardType: TextInputType.number,
              inputFormatters: [CurrencyInputFormatter()],
              decoration: const InputDecoration(
                labelText: 'Nominal Pemasukan',
                hintText: 'Cth: 500.000',
                prefixText: 'Rp ',
                prefixIcon: Icon(Icons.payments_outlined, size: 22),
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorMessage!,
                style: TextStyle(
                  color: theme.colorScheme.error,
                  fontSize: 12.5,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context, false),
          child: const Text('Batal', style: TextStyle(fontSize: 15)),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Simpan', style: TextStyle(fontSize: 15)),
        ),
      ],
    );
  }
}

/// Tonal block showing a labelled amount side by side.
class _AmountPill extends StatelessWidget {
  const _AmountPill({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final int amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 12,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              AppFormatters.rupiah(amount),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
