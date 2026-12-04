import 'package:material_ui/material_ui.dart';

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
  Map<int, int> _expenseTotals = const {};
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

    final BackupPreview preview;
    try {
      preview = await widget.repository.inspectBackup(data);
    } catch (error) {
      _showMessage('Gagal membaca file: $error');
      return;
    }
    if (!mounted) return;

    var strategy = BackupConflictStrategy.skip;
    final useBackupIncomeFor = <String>{};

    if (preview.hasConflicts) {
      final chosen = await showDialog<BackupConflictStrategy>(
        context: context,
        builder: (dialogContext) => _ConflictStrategyDialog(preview: preview),
      );
      if (chosen == null || !mounted) return;
      strategy = chosen;

      if (strategy == BackupConflictStrategy.merge) {
        for (final conflict in preview.conflicts) {
          final choice = await showDialog<_IncomeChoice>(
            context: context,
            builder: (dialogContext) =>
                _IncomeChoiceDialog(conflict: conflict),
          );
          if (choice == null || !mounted) return;
          if (choice == _IncomeChoice.backup) {
            useBackupIncomeFor.add(conflict.key);
          }
        }
      }
    } else {
      final confirmed = await showConfirmDialog(
        context,
        title: 'Impor rekap?',
        message:
            '${preview.totalBudgets} rekap dari file akan ditambahkan ke data '
            'saat ini. Rekap hasil impor menjadi arsip, kecuali belum ada rekap '
            'aktif sama sekali.',
        confirmLabel: 'Impor',
      );
      if (!confirmed || !mounted) return;
    }

    try {
      final summary = await widget.repository.importData(
        data,
        strategy: strategy,
        useBackupIncomeFor: useBackupIncomeFor,
      );
      await _loadBudgets();
      _showMessage(_importSummaryMessage(summary));
    } catch (error) {
      _showMessage('Gagal mengimpor: $error');
    }
  }

  String _importSummaryMessage(BackupImportSummary summary) {
    final parts = <String>[
      if (summary.imported > 0) '${summary.imported} rekap baru',
      if (summary.merged > 0) '${summary.merged} rekap digabung',
      if (summary.replaced > 0) '${summary.replaced} rekap diganti',
      if (summary.skipped > 0) '${summary.skipped} rekap dilewati',
      '${summary.expenses} pengeluaran ditambahkan',
    ];
    return 'Impor selesai: ${parts.join(', ')}.';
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
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 88),
      itemCount: _budgets.length,
      itemBuilder: (context, index) {
        final budget = _budgets[index];
        final spent = _expenseTotals[budget.id] ?? 0;
        final remaining = budget.income - spent;
        final remainingPercent = budget.income > 0
            ? (remaining / budget.income).clamp(0.0, 1.0)
            : 0.0;
        final isLow = remainingPercent <= 0.2;
        final statusColor = isLow
            ? theme.colorScheme.error
            : theme.colorScheme.primary;
        return Card(
          margin: const EdgeInsets.only(bottom: 14),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: BorderRadius.circular(26),
            onTap: () => _openBudget(budget),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant.withValues(alpha: 0.45),
                ),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.shadow.withValues(alpha: 0.08),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          Icons.account_balance_wallet_rounded,
                          color: statusColor,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    budget.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 17,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                                if (budget.archived) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: theme
                                          .colorScheme.surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      'Arsip',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.calendar_today_rounded,
                                  size: 13,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    AppFormatters.dateRange(
                                      budget.startDate,
                                      budget.endDate,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color:
                                          theme.colorScheme.onSurfaceVariant,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (!budget.archived)
                        IconButton(
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          tooltip: 'Hapus rekap',
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 22,
                            color: theme.colorScheme.error,
                          ),
                          onPressed: () => _deleteBudget(budget),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Sisa uang',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        AppFormatters.rupiah(remaining),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: remaining >= 0
                              ? theme.colorScheme.primary
                              : theme.colorScheme.error,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: remainingPercent,
                      minHeight: 9,
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _BudgetStatChip(
                          label: 'Pemasukan',
                          value: AppFormatters.rupiah(budget.income),
                          color: theme.colorScheme.primary,
                          icon: Icons.arrow_downward_rounded,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _BudgetStatChip(
                          label: 'Keluar',
                          value: AppFormatters.rupiah(spent),
                          color: theme.colorScheme.error,
                          icon: Icons.arrow_upward_rounded,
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

class _BudgetStatChip extends StatelessWidget {
  const _BudgetStatChip({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _BackupAction { export, import }

enum _IncomeChoice { local, backup }

/// Lets the user pick what to do with periods that already exist in the app.
class _ConflictStrategyDialog extends StatelessWidget {
  const _ConflictStrategyDialog({required this.preview});

  final BackupPreview preview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final shown = preview.conflicts.take(3).toList();
    final remaining = preview.conflicts.length - shown.length;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.warning_amber_rounded,
                        color: scheme.onPrimaryContainer,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Rekap bentrok ditemukan',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 19,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  '${preview.conflicts.length} rekap di file sudah ada di '
                  'aplikasi dengan judul dan periode yang sama, tetapi isinya '
                  'bisa berbeda.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(
                      alpha: 0.4,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: scheme.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final conflict in shown)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '• ${_conflictLabel(conflict)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      if (remaining > 0)
                        Text(
                          'dan $remaining rekap lainnya',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Pilih cara menangani rekap yang bentrok',
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 10),
                _ConflictOption(
                  icon: Icons.skip_next_rounded,
                  title: 'Lewati',
                  subtitle:
                      'Pertahankan data aplikasi, abaikan rekap dari file.',
                  color: scheme.tertiary,
                  onTap: () =>
                      Navigator.pop(context, BackupConflictStrategy.skip),
                ),
                const SizedBox(height: 8),
                _ConflictOption(
                  icon: Icons.merge_type_rounded,
                  title: 'Gabungkan',
                  subtitle:
                      'Tambahkan pengeluaran yang belum ada; data lokal tetap.',
                  color: scheme.primary,
                  onTap: () =>
                      Navigator.pop(context, BackupConflictStrategy.merge),
                ),
                const SizedBox(height: 8),
                _ConflictOption(
                  icon: Icons.swap_horiz_rounded,
                  title: 'Ganti',
                  subtitle:
                      'Hapus pengeluaran lokal rekap ini, lalu pakai data file.',
                  color: scheme.error,
                  onTap: () =>
                      Navigator.pop(context, BackupConflictStrategy.replace),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Batal'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _conflictLabel(BackupConflict conflict) {
    final range = AppFormatters.dateRange(
      conflict.startDate,
      conflict.endDate,
    );
    final title = conflict.title.trim();
    if (title.isEmpty || title == range) return range;
    return '$title ($range)';
  }
}

/// A selectable, outlined row used inside [_ConflictStrategyDialog].
class _ConflictOption extends StatelessWidget {
  const _ConflictOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: color.withValues(alpha: 0.07),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.32)),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Asked once per conflicting period when merging: keep the local income or
/// take the amount from the backup.
class _IncomeChoiceDialog extends StatelessWidget {
  const _IncomeChoiceDialog({required this.conflict});

  final BackupConflict conflict;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final range = AppFormatters.dateRange(
      conflict.startDate,
      conflict.endDate,
    );
    final title = conflict.title.trim();
    final showTitle = title.isNotEmpty && title != range;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: scheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.sync_alt_rounded,
                        color: scheme.onSecondaryContainer,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Pemasukan rekap bentrok',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 19,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (showTitle)
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                Text(
                  range,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Rekap ini akan digabungkan. Pilih nilai pemasukan yang '
                  'dipakai:',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 14),
                _ConflictOption(
                  icon: Icons.smartphone_rounded,
                  title: 'Pertahankan lokal',
                  subtitle: AppFormatters.rupiah(conflict.localIncome),
                  color: scheme.primary,
                  onTap: () => Navigator.pop(context, _IncomeChoice.local),
                ),
                const SizedBox(height: 8),
                _ConflictOption(
                  icon: Icons.file_download_outlined,
                  title: 'Pakai dari backup',
                  subtitle: AppFormatters.rupiah(conflict.backupIncome),
                  color: scheme.secondary,
                  onTap: () => Navigator.pop(context, _IncomeChoice.backup),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Batal'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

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
