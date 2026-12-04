import 'package:flutter_test/flutter_test.dart';
import 'package:my_pocket/data/budget_repository.dart';
import 'package:my_pocket/data/database/app_database.dart';
import 'package:my_pocket/data/models/budget.dart';
import 'package:my_pocket/data/models/expense.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late AppDatabase database;
  late BudgetRepository repository;

  setUp(() async {
    database =
        await AppDatabase.openWith(databaseFactoryFfi, inMemoryDatabasePath);
    repository = BudgetRepository(database.db);
  });

  tearDown(() async {
    await database.close();
  });

  Future<int> createBudget() {
    return repository.createBudget(
      Budget(
        title: 'Gaji Desember',
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 31),
        income: 5000000,
      ),
    );
  }

  test('creates and reads back a budget', () async {
    final id = await createBudget();

    final budgets = await repository.getBudgets();
    expect(budgets, hasLength(1));
    expect(budgets.single.id, id);
    expect(budgets.single.title, 'Gaji Desember');
    expect(budgets.single.income, 5000000);

    final budget = await repository.getBudget(id);
    expect(budget, isNotNull);
    expect(budget!.startDate, DateTime(2026, 12, 1));
    expect(budget.endDate, DateTime(2026, 12, 31));
    expect(await repository.getBudget(id + 1), isNull);
  });

  test('lists expenses newest date first, then newest insert first', () async {
    final budgetId = await createBudget();

    await repository.createExpense(
      Expense(
        budgetId: budgetId,
        name: 'Lama',
        amount: 10000,
        date: DateTime(2026, 12, 2),
      ),
    );
    await repository.createExpense(
      Expense(
        budgetId: budgetId,
        name: 'Baru',
        amount: 25000,
        date: DateTime(2026, 12, 20),
      ),
    );
    await repository.createExpense(
      Expense(
        budgetId: budgetId,
        name: 'Sama Tanggal',
        amount: 5000,
        date: DateTime(2026, 12, 20),
      ),
    );

    final expenses = await repository.getExpenses(budgetId);
    expect(expenses.map((expense) => expense.name), [
      'Sama Tanggal',
      'Baru',
      'Lama',
    ]);
    expect(expenses.first.amount, 5000);
  });

  test('adds top-up income to the active period', () async {
    final budgetId = await createBudget();

    await repository.addIncome(budgetId, 250000);

    final budget = await repository.getBudget(budgetId);
    expect(budget!.income, 5250000);
  });

  test('carries the remaining money into the next period and archives it',
      () async {
    final firstId = await createBudget();
    await repository.createExpense(
      Expense(
        budgetId: firstId,
        name: 'Makan',
        amount: 1200000,
        date: DateTime(2026, 12, 5),
      ),
    );

    final secondId = await repository.createBudget(
      Budget(
        title: 'Gaji Januari',
        startDate: DateTime(2027, 1, 1),
        endDate: DateTime(2027, 1, 31),
        income: 4000000,
      ),
    );

    final budgets = await repository.getBudgets();
    expect(budgets.first.id, secondId);
    expect(budgets.first.income, 4000000 + 3800000);
    expect(budgets.first.archived, isFalse);

    final archived = budgets.last;
    expect(archived.id, firstId);
    expect(archived.archived, isTrue);

    // The archived period keeps its own numbers for history.
    expect(archived.income, 5000000);
    expect((await repository.getExpenses(firstId)).single.amount, 1200000);
  });

  test('archived periods reject new entries', () async {
    final firstId = await createBudget();
    await repository.createBudget(
      Budget(
        title: 'Gaji Januari',
        startDate: DateTime(2027, 1, 1),
        endDate: DateTime(2027, 1, 31),
        income: 4000000,
      ),
    );

    await expectLater(
      repository.createExpense(
        Expense(
          budgetId: firstId,
          name: 'Terlambat',
          amount: 1000,
          date: DateTime(2026, 12, 31),
        ),
      ),
      throwsStateError,
    );
    expect(await repository.getExpenses(firstId), isEmpty);
  });

  test('deleting a budget also deletes its expenses', () async {
    final budgetId = await createBudget();
    await repository.createExpense(
      Expense(
        budgetId: budgetId,
        name: 'Makan',
        amount: 30000,
        date: DateTime(2026, 12, 5),
      ),
    );

    await repository.deleteBudget(budgetId);

    expect(await repository.getBudgets(), isEmpty);
    expect(await repository.getExpenses(budgetId), isEmpty);
    expect(
      await database.db.query('expenses'),
      isEmpty,
      reason: 'foreign key cascade should remove expenses',
    );
  });

  test('upgrading an empty v1 database keeps data and adds the index',
      () async {
    final tempDir = await databaseFactoryFfi.getDatabasesPath();
    final path =
        '$tempDir/upgrade_test_${DateTime.now().microsecondsSinceEpoch}.db';

    final v1 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE budgets (id INTEGER PRIMARY KEY AUTOINCREMENT, '
            'title TEXT NOT NULL, startDate TEXT NOT NULL, '
            'endDate TEXT NOT NULL, income REAL NOT NULL)',
          );
          await db.execute(
            'CREATE TABLE expenses (id INTEGER PRIMARY KEY AUTOINCREMENT, '
            'budgetId INTEGER NOT NULL, name TEXT NOT NULL, '
            'amount REAL NOT NULL, date TEXT NOT NULL)',
          );
        },
      ),
    );
    await v1.insert('budgets', {
      'title': 'Rekap Lama',
      'startDate': '2026-01-01',
      'endDate': '2026-01-31',
      'income': 1000000,
    });
    await v1.close();

    final upgraded = await AppDatabase.openWith(databaseFactoryFfi, path);
    addTearDown(upgraded.close);

    final budgets = await BudgetRepository(upgraded.db).getBudgets();
    expect(budgets.single.title, 'Rekap Lama');

    final indexes = await upgraded.db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'index'",
    );
    expect(
      indexes.map((row) => row['name']),
      contains('idx_expenses_budget_date'),
    );

    expect(budgets.single.archived, isFalse);
  });

  test('upgrading a v2 database adds the archived flag', () async {
    final tempDir = await databaseFactoryFfi.getDatabasesPath();
    final path =
        '$tempDir/upgrade_v2_test_${DateTime.now().microsecondsSinceEpoch}.db';

    final v2 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE budgets (id INTEGER PRIMARY KEY AUTOINCREMENT, '
            'title TEXT NOT NULL, startDate TEXT NOT NULL, '
            'endDate TEXT NOT NULL, income REAL NOT NULL)',
          );
          await db.execute(
            'CREATE TABLE expenses (id INTEGER PRIMARY KEY AUTOINCREMENT, '
            'budgetId INTEGER NOT NULL, name TEXT NOT NULL, '
            'amount REAL NOT NULL, date TEXT NOT NULL)',
          );
          await db.execute(
            'CREATE INDEX idx_expenses_budget_date '
            'ON expenses (budgetId, date)',
          );
        },
      ),
    );
    await v2.insert('budgets', {
      'title': 'Rekap Lama',
      'startDate': '2026-01-01',
      'endDate': '2026-01-31',
      'income': 1000000,
    });
    await v2.close();

    final upgraded = await AppDatabase.openWith(databaseFactoryFfi, path);
    addTearDown(upgraded.close);

    final budgets = await BudgetRepository(upgraded.db).getBudgets();
    expect(budgets.single.archived, isFalse);
  });

  test('exports everything and imports it into another database', () async {
    final budgetId = await createBudget();
    await repository.createExpense(
      Expense(
        budgetId: budgetId,
        name: 'Makan',
        amount: 25000,
        date: DateTime(2026, 12, 2),
      ),
    );
    await repository.addIncome(budgetId, 500000);

    final data = await repository.exportData();
    expect(data['budgets'], hasLength(1));

    // Reopen a fresh in-memory database to simulate another install.
    await database.close();
    database =
        await AppDatabase.openWith(databaseFactoryFfi, inMemoryDatabasePath);
    repository = BudgetRepository(database.db);

    final summary = await repository.importData(data);
    expect(summary.imported, 1);
    expect(summary.expenses, 1);
    expect(summary.skipped, 0);

    final imported = (await repository.getBudgets()).single;
    expect(imported.title, 'Gaji Desember');
    expect(imported.income, 5500000);
    expect(imported.archived, isFalse);
    final expenses = await repository.getExpenses(imported.id!);
    expect(expenses.single.name, 'Makan');
    expect(expenses.single.amount, 25000);
  });

  test('import skips periods that already exist', () async {
    await createBudget();
    final data = await repository.exportData();

    final summary = await repository.importData(data);
    expect(summary.imported, 0);
    expect(summary.skipped, 1);
    expect(await repository.getBudgets(), hasLength(1));
  });

  test('rejects files that are not a MyPocket backup', () async {
    await expectLater(
      repository.importData({'hello': 'world'}),
      throwsFormatException,
    );
    await expectLater(
      repository.importData(const []),
      throwsFormatException,
    );
    await expectLater(
      repository.importData(<String, Object?>{
        'budgets': [
          {'title': 'Tanpa tanggal', 'income': 1000},
        ],
      }),
      throwsFormatException,
    );
  });
}
