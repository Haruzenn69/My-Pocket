import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:my_pocket/app.dart';
import 'package:my_pocket/data/budget_repository.dart';
import 'package:my_pocket/data/database/app_database.dart';
import 'package:my_pocket/data/models/budget.dart';
import 'package:my_pocket/data/models/expense.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  late AppDatabase database;
  late BudgetRepository repository;

  setUp(() async {
    // No separate isolate: responses must resolve inside the fake-async zone
    // that widget tests run in, otherwise pumpAndSettle never settles.
    database = await AppDatabase.openWith(
      databaseFactoryFfiNoIsolate,
      inMemoryDatabasePath,
    );
    repository = BudgetRepository(database.db);
  });

  tearDown(() async {
    await database.close();
  });

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      MyPocketApp(repository: repository, initialThemeMode: ThemeMode.light),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the empty state when there are no budgets', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.text('My Pocket'), findsOneWidget);
    expect(find.text('Belum ada rekap keuangan'), findsOneWidget);
    expect(find.text('Buat Rekap Baru'), findsOneWidget);
  });

  testWidgets('lists an existing budget and opens its detail', (tester) async {
    await repository.createBudget(
      Budget(
        title: 'Gaji Desember',
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 31),
        income: 5000000,
      ),
    );
    await repository.createExpense(
      Expense(
        budgetId: 1,
        name: 'Belanja Bulanan',
        amount: 250000,
        date: DateTime(2026, 12, 5),
      ),
    );

    await pumpApp(tester);

    expect(find.text('Gaji Desember'), findsOneWidget);
    expect(find.textContaining('5.000.000'), findsOneWidget);

    await tester.tap(find.text('Gaji Desember'));
    await tester.pumpAndSettle();

    expect(find.text('Gaji Desember'), findsOneWidget);
    expect(find.text('Sisa Uang'), findsOneWidget);
    expect(find.text('Daftar Pengeluaran'), findsOneWidget);
    expect(find.text('Belanja Bulanan'), findsOneWidget);
    // The nominal appears in the summary, the highlight, and the table.
    expect(find.textContaining('250.000'), findsWidgets);
  });

  testWidgets('creates a budget from the add form', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Buat Rekap Baru'));
    await tester.pumpAndSettle();

    expect(find.text('Informasi Utama'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Rekap (Opsional)'),
      'Rekap Uji',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Total Pemasukan'),
      '1500000',
    );
    await tester.tap(find.text('Simpan Rekap'));
    await tester.pumpAndSettle();

    expect(find.text('Rekap Uji'), findsOneWidget);
    expect(find.text('Belum ada rekap keuangan'), findsNothing);
  });

  testWidgets('rejects saving a budget without income', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('Buat Rekap Baru'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Simpan Rekap'));
    await tester.pumpAndSettle();

    expect(find.text('Masukkan nominal valid'), findsOneWidget);
    expect(await repository.getBudgets(), isEmpty);
  });

  testWidgets('adds income from the detail screen', (tester) async {
    await repository.createBudget(
      Budget(
        title: 'Gaji Desember',
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 31),
        income: 5000000,
      ),
    );

    await pumpApp(tester);
    await tester.tap(find.text('Gaji Desember'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tambah Pemasukan'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '500000');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Rp 5.500.000'), findsWidgets);
    expect((await repository.getBudgets()).single.income, 5500000);
  });

  testWidgets('cancels the expense dialog without crashing', (tester) async {
    await repository.createBudget(
      Budget(
        title: 'Gaji Desember',
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 31),
        income: 5000000,
      ),
    );

    await pumpApp(tester);
    await tester.tap(find.text('Gaji Desember'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tambah Pengeluaran'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(1), '120000');
    await tester.pump();

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Belum ada pengeluaran.'), findsOneWidget);
  });

  testWidgets('edits a budget from the detail screen', (tester) async {
    await repository.createBudget(
      Budget(
        title: 'Gaji Desember',
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 31),
        income: 5000000,
      ),
    );

    await pumpApp(tester);
    await tester.tap(find.text('Gaji Desember'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Edit rekap'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Rekap'), findsOneWidget);
    expect(find.text('Simpan Perubahan'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Rekap (Opsional)'),
      'Rekap Revisi',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Total Pemasukan'),
      '7500000',
    );
    await tester.tap(find.text('Simpan Perubahan'));
    await tester.pumpAndSettle();

    expect(find.text('Rekap Revisi'), findsWidgets);
    expect(find.text('Rp 7.500.000'), findsWidgets);
    expect((await repository.getBudgets()).single.income, 7500000);
  });

  testWidgets('deletes a budget after confirmation', (tester) async {
    await repository.createBudget(
      Budget(
        title: 'Rekap Lama',
        startDate: DateTime(2026, 11, 1),
        endDate: DateTime(2026, 11, 30),
        income: 2000000,
      ),
    );

    await pumpApp(tester);

    await tester.tap(find.byTooltip('Hapus rekap'));
    await tester.pumpAndSettle();

    expect(find.text('Hapus rekap?'), findsOneWidget);

    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada rekap keuangan'), findsOneWidget);
    expect(await repository.getBudgets(), isEmpty);
  });
}
