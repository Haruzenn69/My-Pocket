import 'package:flutter/material.dart';

import '../core/app_formatters.dart';
import '../core/backup_files.dart';
import '../data/budget_repository.dart';
import '../data/models/budget.dart';
import '../widgets/confirm_dialog.dart';
import 'add_budget_screen.dart';
import 'budget_detail_screen.dart';

class BudgetListScreen extends StatefulWidget {
  const BudgetListScreen({
    super.key,
    required this.repository,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.systemColorsEnabled,
    required this.onSystemColorsChanged,
  });

  final BudgetRepository repository;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final bool systemColorsEnabled;
  final ValueChanged<bool> onSystemColorsChanged;

  @override
  State<BudgetListScreen> createState() => _BudgetListScreenState();
}

class _BudgetListScreenState extends State<BudgetListScreen> {
  List<Budget> _budgets = const [];
  Map<int, double> _expenseTotals = const {};
  bool _isLoading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _loadBudgets();
  }

  Future<void> _loadBudgets() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final budgets = await widget.repository.getBudgets();
      final totals = await widget.repository.getExpenseTotals();
      if (!mounted) return;
      setState(() {
        _budgets = budgets;
        _expenseTotals = totals;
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

  Future<void> _openAddBudget() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => AddBudgetScreen(repository: widget.repository),
      ),
    );
    if (created == true) {
      await _loadBudgets();
    }
  }

  Future<void> _openBudget(Budget budget) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BudgetDetailScreen(
          repository: widget.repository,
          budgetId: budget.id!,
        ),
      ),
    );
    await _loadBudgets();
  }

  Future<void> _deleteBudget(Budget budget) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Hapus rekap?',
      message:
          '"${budget.title}" beserta seluruh pengeluarannya akan dihapus '
          'secara permanen.',
    );
    if (!confirmed) return;

    try {
      await widget.repository.deleteBudget(budget.id!);
      await _loadBudgets();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal menghapus rekap: $error')));
    }
  }

  Future<void> _showAppearanceSettings() async {
    var systemColors = widget.systemColorsEnabled;
    var mode = widget.themeMode;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final theme = Theme.of(context);
          final scheme = theme.colorScheme;
          final palette = [
            scheme.primary,
            scheme.secondary,
            scheme.tertiary,
            scheme.primaryContainer,
            scheme.secondaryContainer,
            scheme.tertiaryContainer,
          ];

          return Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              0,
              24,
              24 + MediaQuery.viewInsetsOf(sheetContext).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Tampilan', style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  'Atur mode terang/gelap dan sumber warna aplikasi.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                Text('Mode', style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final entry in const {
                      ThemeMode.system: 'Sistem',
                      ThemeMode.light: 'Terang',
                      ThemeMode.dark: 'Gelap',
                    }.entries)
                      ChoiceChip(
                        label: Text(entry.value),
                        selected: mode == entry.key,
                        onSelected: (_) {
                          setSheetState(() => mode = entry.key);
                          widget.onThemeModeChanged(entry.key);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Text('Warna bawaan', style: theme.textTheme.labelLarge),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final color in palette)
                      Container(
                        width: 30,
                        height: 30,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: scheme.surfaceContainerLow,
                            width: 2,
                          ),
                        ),
                      ),
                    const Spacer(),
                    Text(
                      'Kawaii',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Ikuti warna wallpaper'),
                  subtitle: Text(
                    'Memakai palet Material You dari sistem (Android 12+). '
                    'Matikan untuk tetap memakai warna cream kawaii bawaan.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  value: systemColors,
                  onChanged: (value) {
                    setSheetState(() => systemColors = value);
                    widget.onSystemColorsChanged(value);
                  },
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    child: const Text('Selesai'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _exportData() async {
    final fileName = await showDialog<String>(
      context: context,
      builder: (dialogContext) =>
          _ExportDialog(defaultName: BackupFiles.defaultFileName()),
    );
    if (fileName == null || !mounted) return;

    try {
      final data = await widget.repository.exportData();
      final location = await BackupFiles.saveToDownloads(
        fileName: fileName,
        data: data,
      );
      _showMessage('Rekap diekspor ke $location');
    } catch (error) {
      _showMessage('Gagal mengekspor: $error');
    }
  }

  Future<void> _importData() async {
    final Map<String, Object?>? data;
    try {
      data = await BackupFiles.pickBackup();
    } catch (error) {
      _showMessage('Gagal membaca file: $error');
      return;
    }
    if (data == null || !mounted) return;

    final confirmed = await showConfirmDialog(
      context,
      title: 'Impor rekap?',
      message:
          'Rekap dari file akan ditambahkan ke data saat ini. Rekap yang '
          'sama (nama dan periode) dilewati. Rekap hasil impor menjadi arsip, '
          'kecuali belum ada rekap aktif sama sekali.',
      confirmLabel: 'Impor',
    );
    if (!confirmed) return;

    try {
      final summary = await widget.repository.importData(data);
      await _loadBudgets();
      _showMessage(
        '${summary.imported} rekap dan ${summary.expenses} pengeluaran '
        'diimpor, ${summary.skipped} rekap dilewati.',
      );
    } catch (error) {
      _showMessage('Gagal mengimpor: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.15,
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.account_balance_wallet,
                          color: theme.colorScheme.primary,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'My Pocket',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                          Text(
                            'Dashboard Keuangan',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      PopupMenuButton<_BackupAction>(
                        tooltip: 'Data rekap',
                        icon: const Icon(Icons.more_vert, size: 24),
                        onSelected: (action) {
                          switch (action) {
                            case _BackupAction.export:
                              _exportData();
                            case _BackupAction.import:
                              _importData();
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: _BackupAction.export,
                            child: ListTile(
                              leading: Icon(Icons.upload_file_outlined),
                              title: Text('Ekspor data'),
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                          PopupMenuItem(
                            value: _BackupAction.import,
                            child: ListTile(
                              leading: Icon(Icons.file_download_outlined),
                              title: Text('Impor data'),
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.palette_outlined,
                          size: 24,
                          color: widget.systemColorsEnabled
                              ? theme.colorScheme.primary
                              : null,
                        ),
                        onPressed: _showAppearanceSettings,
                        tooltip: 'Tampilan',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Text(
                'Daftar Rekap',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(child: _buildContent(theme)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddBudget,
        label: const Text(
          'Buat Rekap Baru',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        icon: const Icon(Icons.add, size: 22),
      ),
    );
  }

  Widget _buildContent(ThemeData theme) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 56,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 12),
              Text('Gagal memuat data', style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                '$_error',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loadBudgets,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (_budgets.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.folder_open_outlined,
              size: 64,
              color: theme.colorScheme.primary.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 12),
            Text(
              'Belum ada rekap keuangan',
              style: theme.textTheme.titleMedium?.copyWith(fontSize: 16),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _budgets.length,
      itemBuilder: (context, index) {
        final budget = _budgets[index];
        final spent = _expenseTotals[budget.id] ?? 0;
        final remaining = budget.income - spent;
        final remainingPercent = budget.income > 0
            ? (remaining / budget.income).clamp(0.0, 1.0)
            : 0.0;
        final isLow = remainingPercent <= 0.2;
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _openBudget(budget),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                budget.title,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            if (budget.archived) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      theme.colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Arsip',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (!budget.archived)
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          tooltip: 'Hapus rekap',
                          icon: Icon(
                            Icons.delete_outline,
                            size: 22,
                            color: theme.colorScheme.error,
                          ),
                          onPressed: () => _deleteBudget(budget),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 14,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        AppFormatters.dateRange(
                          budget.startDate,
                          budget.endDate,
                        ),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Sisa',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        AppFormatters.rupiah(remaining),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: remaining >= 0
                              ? theme.colorScheme.primary
                              : theme.colorScheme.error,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(100),
                    child: LinearProgressIndicator(
                      value: remainingPercent,
                      minHeight: 8,
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isLow
                            ? theme.colorScheme.error
                            : theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Pemasukan ${AppFormatters.rupiah(budget.income)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        'Keluar ${AppFormatters.rupiah(spent)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

enum _BackupAction { export, import }

/// Asks for the file name of an export. Returns null when cancelled; the
/// chosen name is sanitized again by [BackupFiles] before saving.
class _ExportDialog extends StatefulWidget {
  const _ExportDialog({required this.defaultName});

  final String defaultName;

  @override
  State<_ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<_ExportDialog> {
  final _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.defaultName;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    Navigator.pop(context, BackupFiles.sanitizeFileName(_nameController.text));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Ekspor Data Rekap'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'File disimpan ke folder Download di perangkat ini.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _nameController,
            autofocus: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(
              labelText: 'Nama file',
              prefixIcon: const Icon(Icons.description_outlined, size: 22),
              suffixText: '.${BackupFiles.extension}',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _save, child: const Text('Simpan')),
      ],
    );
  }
}
