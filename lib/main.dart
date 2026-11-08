import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:intl/date_symbol_data_local.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  runApp(const MyPocketApp());
}

class CurrencyInputFormatter extends TextInputFormatter {
  final NumberFormat _formatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isEmpty) {
      return newValue.copyWith(text: '');
    }

    String digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return newValue.copyWith(text: '');
    }

    double value = double.parse(digits);
    String formatted = _formatter.format(value).replaceAll(r' ', '');

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  static double parse(String text) {
    String digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    return double.tryParse(digits) ?? 0.0;
  }
}

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('my_pocket_stable.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, filePath);
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE budgets (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            startDate TEXT NOT NULL,
            endDate TEXT NOT NULL,
            income REAL NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE expenses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            budgetId INTEGER NOT NULL,
            name TEXT NOT NULL,
            amount REAL NOT NULL,
            date TEXT NOT NULL,
            FOREIGN KEY (budgetId) REFERENCES budgets (id) ON DELETE CASCADE
          )
        ''');
      },
    );
  }

  Future<int> createBudget(String title, String startDate, String endDate, double income) async {
    final db = await database;
    return await db.insert('budgets', {
      'title': title,
      'startDate': startDate,
      'endDate': endDate,
      'income': income,
    });
  }

  Future<List<Map<String, dynamic>>> getBudgets() async {
    final db = await database;
    return await db.query('budgets', orderBy: 'id DESC');
  }

  Future<Map<String, dynamic>?> getBudget(int id) async {
    final db = await database;
    final results = await db.query('budgets', where: 'id = ?', whereArgs: [id]);
    return results.isNotEmpty ? results.first : null;
  }

  Future<int> deleteBudget(int id) async {
    final db = await database;
    await db.delete('expenses', where: 'budgetId = ?', whereArgs: [id]);
    return await db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> addExpense(int budgetId, String name, double amount, String date) async {
    final db = await database;
    return await db.insert('expenses', {
      'budgetId': budgetId,
      'name': name,
      'amount': amount,
      'date': date,
    });
  }

  Future<List<Map<String, dynamic>>> getExpenses(int budgetId) async {
    final db = await database;
    return await db.query('expenses', where: 'budgetId = ?', whereArgs: [budgetId], orderBy: 'id DESC');
  }

  Future<int> deleteExpense(int id) async {
    final db = await database;
    return await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }
}

class MyPocketApp extends StatelessWidget {
  const MyPocketApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MyPocketAppContent();
  }
}

class MyPocketAppContent extends StatefulWidget {
  const MyPocketAppContent({super.key});

  @override
  State<MyPocketAppContent> createState() => _MyPocketAppState();
}

class _MyPocketAppState extends State<MyPocketAppContent> {
  ThemeMode _themeMode = ThemeMode.system;

  void toggleTheme(ThemeMode mode) {
    setState(() {
      _themeMode = mode;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lightColorScheme = ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D32));
    final darkColorScheme = ColorScheme.fromSeed(seedColor: const Color(0xFF4CAF50), brightness: Brightness.dark);

    return MaterialApp(
      title: 'MyPocket',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: lightColorScheme,
        scaffoldBackgroundColor: lightColorScheme.surface,
        cardTheme: CardThemeData(
          color: lightColorScheme.surfaceContainerLow,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: lightColorScheme.outlineVariant.withValues(alpha: 0.5), width: 1),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: false,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: lightColorScheme.outline),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: lightColorScheme.outline.withValues(alpha: 0.5)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: lightColorScheme.primary, width: 2),
          ),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: darkColorScheme,
        scaffoldBackgroundColor: darkColorScheme.surface,
        cardTheme: CardThemeData(
          color: darkColorScheme.surfaceContainerLow,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: darkColorScheme.outlineVariant.withValues(alpha: 0.3), width: 1),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: false,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: darkColorScheme.outline),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: darkColorScheme.outline.withValues(alpha: 0.5)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: darkColorScheme.primary, width: 2),
          ),
        ),
      ),
      home: BudgetListScreen(
        themeMode: _themeMode,
        onThemeChanged: toggleTheme,
      ),
    );
  }
}

class BudgetListScreen extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;

  const BudgetListScreen({super.key, required this.themeMode, required this.onThemeChanged});

  @override
  State<BudgetListScreen> createState() => _BudgetListScreenState();
}

class _BudgetListScreenState extends State<BudgetListScreen> {
  List<Map<String, dynamic>> _budgets = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBudgets();
  }

  Future<void> _loadBudgets() async {
    setState(() => _isLoading = true);
    final data = await DatabaseHelper.instance.getBudgets();
    setState(() {
      _budgets = data;
      _isLoading = false;
    });
  }

  void _navigateToAddBudget() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (BuildContext ctx) => const AddBudgetScreen()),
    );
    if (result == true) {
      _loadBudgets();
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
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
                          color: theme.colorScheme.primary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(Icons.account_balance_wallet, color: theme.colorScheme.primary, size: 26),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('MyPocket', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, fontSize: 20)),
                          Text('Dashboard Keuangan', style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant, fontSize: 14)),
                        ],
                      ),
                    ],
                  ),
                  IconButton(
                    icon: Icon(widget.themeMode == ThemeMode.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, size: 24),
                    onPressed: () {
                      if (widget.themeMode == ThemeMode.dark) {
                        widget.onThemeChanged(ThemeMode.light);
                      } else {
                        widget.onThemeChanged(ThemeMode.dark);
                      }
                    },
                    tooltip: 'Ganti Tema',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Text('Daftar Rekap', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, fontSize: 18)),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _budgets.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.folder_open_outlined, size: 64, color: theme.colorScheme.primary.withValues(alpha: 0.4)),
                              const SizedBox(height: 12),
                              Text('Belum ada rekap keuangan', style: theme.textTheme.titleMedium?.copyWith(fontSize: 16)),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _budgets.length,
                          itemBuilder: (context, index) {
                            final b = _budgets[index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (BuildContext ctx) => BudgetDetailScreen(budgetId: b['id']),
                                    ),
                                  );
                                  _loadBudgets();
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              b['title'],
                                              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, fontSize: 16),
                                            ),
                                          ),
                                          IconButton(
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(),
                                            icon: const Icon(Icons.delete_outline, size: 22, color: Colors.redAccent),
                                            onPressed: () async {
                                              await DatabaseHelper.instance.deleteBudget(b['id']);
                                              _loadBudgets();
                                            },
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Icon(Icons.calendar_today, size: 14, color: theme.colorScheme.primary),
                                          const SizedBox(width: 8),
                                          Text(
                                            '${b['startDate']} s/d ${b['endDate']}',
                                            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant, fontSize: 13),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 14),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                        decoration: BoxDecoration(
                                          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text('Pemasukan', style: theme.textTheme.bodyMedium?.copyWith(fontSize: 14)),
                                            Text(
                                              currencyFormatter.format(b['income']),
                                              style: theme.textTheme.titleMedium?.copyWith(
                                                fontWeight: FontWeight.bold,
                                                color: theme.colorScheme.primary,
                                                fontSize: 15,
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
                          },
                        ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateToAddBudget,
        label: const Text('Buat Rekap Baru', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        icon: const Icon(Icons.add, size: 22),
      ),
    );
  }
}

class AddBudgetScreen extends StatefulWidget {
  const AddBudgetScreen({super.key});

  @override
  State<AddBudgetScreen> createState() => _AddBudgetScreenState();
}

class _AddBudgetScreenState extends State<AddBudgetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _incomeController = TextEditingController();
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 30));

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
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  void _saveBudget() async {
    if (_formKey.currentState!.validate()) {
      final formatterName = DateFormat('d MMMM yyyy', 'id_ID');
      final startFormatted = formatterName.format(_startDate);
      final endFormatted = formatterName.format(_endDate);

      final title = _titleController.text.trim().isEmpty 
          ? '$startFormatted - $endFormatted' 
          : _titleController.text.trim();

      final income = CurrencyInputFormatter.parse(_incomeController.text);
      final startStr = DateFormat('yyyy-MM-dd').format(_startDate);
      final endStr = DateFormat('yyyy-MM-dd').format(_endDate);

      await DatabaseHelper.instance.createBudget(title, startStr, endStr, income);
      if (mounted) {
        Navigator.pop(context, true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormatter = DateFormat('dd MMM yyyy', 'id_ID');
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Buat Rekap Baru', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: theme.scaffoldBackgroundColor,
        surfaceTintColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Informasi Utama', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, fontSize: 16)),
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
                          prefixIcon: Icon(Icons.account_balance_wallet_outlined, size: 22),
                        ),
                        validator: (v) => v == null || v.isEmpty || CurrencyInputFormatter.parse(v) <= 0 ? 'Masukkan nominal valid' : null,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Periode Rekap', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 6),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Tanggal Mulai', style: TextStyle(fontSize: 14)),
                        subtitle: Text(dateFormatter.format(_startDate), style: TextStyle(fontWeight: FontWeight.bold, color: theme.colorScheme.primary, fontSize: 14)),
                        trailing: const Icon(Icons.calendar_today, size: 18),
                        onTap: () => _selectDate(context, true),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Tanggal Selesai', style: TextStyle(fontSize: 14)),
                        subtitle: Text(dateFormatter.format(_endDate), style: TextStyle(fontWeight: FontWeight.bold, color: theme.colorScheme.primary, fontSize: 14)),
                        trailing: const Icon(Icons.calendar_today, size: 18),
                        onTap: () => _selectDate(context, false),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _saveBudget,
                icon: const Icon(Icons.check, size: 20),
                label: const Text('Simpan Rekap', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class BudgetDetailScreen extends StatefulWidget {
  final int budgetId;
  const BudgetDetailScreen({super.key, required this.budgetId});

  @override
  State<BudgetDetailScreen> createState() => _BudgetDetailScreenState();
}

class _BudgetDetailScreenState extends State<BudgetDetailScreen> {
  Map<String, dynamic>? _budget;
  List<Map<String, dynamic>> _expenses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final b = await DatabaseHelper.instance.getBudget(widget.budgetId);
    final e = await DatabaseHelper.instance.getExpenses(widget.budgetId);
    setState(() {
      _budget = b;
      _expenses = e;
      _isLoading = false;
    });
  }

  void _showAddExpenseDialog(BuildContext parentContext) {
    final nameController = TextEditingController();
    final amountController = TextEditingController();
    DateTime expenseDate = DateTime.now();

    showDialog(
      context: parentContext,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext dialogContext, StateSetter setStateDialog) {
            final dialogTheme = Theme.of(dialogContext);
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: dialogTheme.colorScheme.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.receipt_long, color: dialogTheme.colorScheme.primary, size: 20),
                  ),
                  const SizedBox(width: 10),
                  const Text('Tambah Pengeluaran', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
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
                        prefixIcon: Icon(Icons.shopping_cart_outlined, size: 22),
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
                        side: BorderSide(color: dialogTheme.colorScheme.outline.withValues(alpha: 0.5)),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      leading: Icon(Icons.calendar_today, color: dialogTheme.colorScheme.primary, size: 20),
                      title: const Text('Tanggal', style: TextStyle(fontSize: 13)),
                      subtitle: Text(DateFormat('yyyy-MM-dd').format(expenseDate), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: dialogContext,
                          initialDate: expenseDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setStateDialog(() => expenseDate = picked);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Batal', style: TextStyle(fontSize: 15)),
                ),
                FilledButton(
                  onPressed: () async {
                    final name = nameController.text;
                    final amount = CurrencyInputFormatter.parse(amountController.text);
                    if (name.isNotEmpty && amount > 0) {
                      await DatabaseHelper.instance.addExpense(
                        widget.budgetId,
                        name,
                        amount,
                        DateFormat('yyyy-MM-dd').format(expenseDate),
                      );
                      if (dialogContext.mounted) Navigator.pop(dialogContext);
                      if (mounted) _loadData();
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
  }

  Future<void> _exportPdf() async {
    if (_budget == null) return;
    final pdf = pw.Document();

    final currencyFormatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    double totalExpense = _expenses.fold(0, (sum, item) => sum + (item['amount'] as num));
    double remaining = (_budget!['income'] as num) - totalExpense;

    pdf.addPage(
      pw.Page(
        build: (pw.Context ctx) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Rekap Keuangan: ${_budget!['title']}', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 8),
              pw.Text('Periode: ${_budget!['startDate']} s/d ${_budget!['endDate']}'),
              pw.SizedBox(height: 12),
              pw.Text('Pemasukan: ${currencyFormatter.format(_budget!['income'])}'),
              pw.Text('Total Pengeluaran: ${currencyFormatter.format(totalExpense)}'),
              pw.Text('Sisa Uang: ${currencyFormatter.format(remaining)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 20),
              pw.Text('Daftar Pengeluaran', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 8),
              pw.TableHelper.fromTextArray(
                headers: ['No', 'Tanggal', 'Nama Pengeluaran', 'Nominal'],
                data: List<List<String>>.generate(_expenses.length, (index) {
                  final e = _expenses[index];
                  return [
                    '${index + 1}',
                    e['date'],
                    e['name'],
                    currencyFormatter.format(e['amount']),
                  ];
                }),
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Rekap')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_budget == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Rekap')),
        body: const Center(child: Text('Data tidak ditemukan')),
      );
    }

    final currencyFormatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    double totalExpense = _expenses.fold(0, (sum, item) => sum + (item['amount'] as num));
    double remaining = (_budget!['income'] as num) - totalExpense;
    double income = (_budget!['income'] as num).toDouble();
    double spentPercent = income > 0 ? (totalExpense / income).clamp(0.0, 1.0) : 0.0;

    Map<String, dynamic>? highestExpense;
    if (_expenses.isNotEmpty) {
      highestExpense = _expenses.reduce((a, b) => (a['amount'] as num) > (b['amount'] as num) ? a : b);
    }

    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_budget!['title'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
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
                        Icon(Icons.calendar_month, size: 16, color: theme.colorScheme.primary),
                        const SizedBox(width: 8),
                        Text('Periode: ${_budget!['startDate']} s/d ${_budget!['endDate']}', style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500, fontSize: 13)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Sisa Uang', style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant, fontSize: 14)),
                        Text(
                          currencyFormatter.format(remaining),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: remaining >= 0 ? theme.colorScheme.primary : Colors.redAccent,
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
                        backgroundColor: theme.colorScheme.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          spentPercent > 0.8 ? Colors.redAccent : theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Pemasukan: ${currencyFormatter.format(income)}', style: theme.textTheme.bodyMedium?.copyWith(fontSize: 13)),
                        Text('Keluar: ${currencyFormatter.format(totalExpense)}', style: theme.textTheme.bodyMedium?.copyWith(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 13)),
                      ],
                    ),
                    if (highestExpense != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '💡 Pengeluaran Terbesar: ${highestExpense['name']} (${currencyFormatter.format(highestExpense['amount'])})',
                          style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500, fontSize: 12),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Daftar Pengeluaran', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, fontSize: 16)),
                Text('${_expenses.length} item', style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant, fontSize: 13)),
              ],
            ),
          ),
          Expanded(
            child: _expenses.isEmpty
                ? Center(
                    child: Text('Belum ada pengeluaran.', style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant, fontSize: 14)),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _expenses.length,
                    itemBuilder: (context, index) {
                      final e = _expenses[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          title: Text(e['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          subtitle: Text(e['date'], style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 12)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(currencyFormatter.format(e['amount']), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent, fontSize: 14)),
                              IconButton(
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                icon: const Icon(Icons.delete_outline, size: 20, color: Colors.grey),
                                onPressed: () async {
                                  await DatabaseHelper.instance.deleteExpense(e['id']);
                                  _loadData();
                                },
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
        onPressed: () => _showAddExpenseDialog(context),
        label: const Text('Tambah Pengeluaran', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        icon: const Icon(Icons.add, size: 22),
      ),
    );
  }
}
