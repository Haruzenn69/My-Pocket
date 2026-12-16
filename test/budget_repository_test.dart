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

  test('deleting the active period restores the previous archived period',
      () async {
    final firstId = await createBudget();
    await repository.createBudget(
      Budget(
        title: 'Gaji Januari',
        startDate: DateTime(2027, 1, 1),
        endDate: DateTime(2027, 1, 31),
        income: 4000000,
      ),
    );
    final secondId = (await repository.getActiveBudget())!.id!;

    await repository.deleteBudget(secondId);

    final budgets = await repository.getBudgets();
    expect(budgets, hasLength(1));
    expect(budgets.single.id, firstId);
    expect(budgets.single.archived, isFalse);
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

  test('rounds fractional legacy money values on read', () async {
    final id = await database.db.insert('budgets', {
      'title': 'Pecahan',
      'startDate': '2026-12-01',
      'endDate': '2026-12-31',
      'income': 1000.49,
    });
    await database.db.insert('expenses', {
      'budgetId': id,
      'name': 'Pecahan',
      'amount': 200.51,
      'date': '2026-12-02',
    });

    final budget = await repository.getBudget(id);
    expect(budget!.income, 1000);

    final expenses = await repository.getExpenses(id);
    expect(expenses.single.amount, 201);
    expect(await repository.getCarryOver(), isNotNull);
  });

  test('carry-over uses whole Rupiah and never leaves a fraction', () async {
    final firstId = await createBudget();
    await database.db.insert('expenses', {
      'budgetId': firstId,
      'name': 'Legacy',
      'amount': 1200000.4,
      'date': '2026-12-05',
    });

    final carryOver = await repository.getCarryOver();
    expect(carryOver!.amount, 5000000 - 1200000);
    expect(carryOver.amount, isA<int>());
  });

  test('updates an active period and rejects an archived one', () async {
    final firstId = await createBudget();
    await repository.updateBudget(
      Budget(
        id: firstId,
        title: 'Revisi Desember',
        startDate: DateTime(2026, 12, 2),
        endDate: DateTime(2026, 12, 30),
        income: 6000000,
      ),
    );

    final updated = await repository.getBudget(firstId);
    expect(updated!.title, 'Revisi Desember');
    expect(updated.startDate, DateTime(2026, 12, 2));
    expect(updated.income, 6000000);

    await repository.createBudget(
      Budget(
        title: 'Gaji Januari',
        startDate: DateTime(2027, 1, 1),
        endDate: DateTime(2027, 1, 31),
        income: 4000000,
      ),
    );

    await expectLater(
      repository.updateBudget(
        Budget(
          id: firstId,
          title: 'Tidak boleh',
          startDate: DateTime(2026, 12, 2),
          endDate: DateTime(2026, 12, 30),
          income: 1,
        ),
      ),
      throwsStateError,
    );
  });

  test('deleting an expense in an archived period is rejected', () async {
    final firstId = await createBudget();
    final expenseId = await repository.createExpense(
      Expense(
        budgetId: firstId,
        name: 'Makan',
        amount: 10000,
        date: DateTime(2026, 12, 5),
      ),
    );
    await repository.createBudget(
      Budget(
        title: 'Gaji Januari',
        startDate: DateTime(2027, 1, 1),
        endDate: DateTime(2027, 1, 31),
        income: 4000000,
      ),
    );

    await expectLater(
      repository.deleteExpense(expenseId),
      throwsStateError,
    );
    expect(await repository.getExpenses(firstId), hasLength(1));
  });

  test('imports fractional money as whole Rupiah', () async {
    final summary = await repository.importData(<String, Object?>{
      'budgets': [
        {
          'title': 'Impor Pecahan',
          'startDate': '2026-01-01',
          'endDate': '2026-01-31',
          'income': 1000.6,
          'expenses': [
            {'name': 'Kopi', 'amount': 10.4, 'date': '2026-01-02'},
          ],
        },
      ],
    });

    expect(summary.imported, 1);
    final budget = (await repository.getBudgets()).single;
    expect(budget.income, 1001);
    expect((await repository.getExpenses(budget.id!)).single.amount, 10);
  });

  test('a partially invalid backup rolls back every period', () async {
    await expectLater(
      repository.importData(<String, Object?>{
        'budgets': [
          {
            'title': 'Valid',
            'startDate': '2026-01-01',
            'endDate': '2026-01-31',
            'income': 1000,
            'expenses': const [],
          },
          {'title': 'Rusak', 'income': 2000},
        ],
      }),
      throwsFormatException,
    );

    expect(await repository.getBudgets(), isEmpty);
    expect(await database.db.query('expenses'), isEmpty);
  });

  Map<String, Object?> conflictingBackup() => {
    'budgets': [
      {
        'title': 'Gaji Desember',
        'startDate': '2026-12-01',
        'endDate': '2026-12-31',
        'income': 7000000,
        'expenses': [
          {'name': 'Makan', 'amount': 10000, 'date': '2026-12-05'},
          {'name': 'Bensin', 'amount': 20000, 'date': '2026-12-06'},
        ],
      },
    ],
  };

  test('inspectBackup reports conflicts without writing', () async {
    final id = await createBudget();
    await repository.createExpense(
      Expense(
        budgetId: id,
        name: 'Makan',
        amount: 10000,
        date: DateTime(2026, 12, 5),
      ),
    );

    final preview = await repository.inspectBackup(conflictingBackup());

    expect(preview.totalBudgets, 1);
    expect(preview.newBudgets, 0);
    expect(preview.hasConflicts, isTrue);
    final conflict = preview.conflicts.single;
    expect(conflict.title, 'Gaji Desember');
    expect(conflict.localIncome, 5000000);
    expect(conflict.backupIncome, 7000000);
    expect(conflict.newExpenses, 1);

    // Nothing was written while inspecting.
    expect(await repository.getExpenses(id), hasLength(1));
    expect((await repository.getBudget(id))!.income, 5000000);
  });

  test('merge adds only missing expenses and keeps local income', () async {
    final id = await createBudget();
    await repository.createExpense(
      Expense(
        budgetId: id,
        name: 'Makan',
        amount: 10000,
        date: DateTime(2026, 12, 5),
      ),
    );

    final summary = await repository.importData(
      conflictingBackup(),
      strategy: BackupConflictStrategy.merge,
    );

    expect(summary.merged, 1);
    expect(summary.imported, 0);
    expect(summary.expenses, 1);

    final budget = await repository.getBudget(id);
    expect(budget!.income, 5000000);
    final expenses = await repository.getExpenses(id);
    expect(expenses.map((expense) => expense.name), ['Bensin', 'Makan']);
  });

  test('merge can take the backup income per conflict', () async {
    final id = await createBudget();
    final conflict = (await repository
        .inspectBackup(conflictingBackup())).conflicts.single;

    await repository.importData(
      conflictingBackup(),
      strategy: BackupConflictStrategy.merge,
      useBackupIncomeFor: {conflict.key},
    );

    expect((await repository.getBudget(id))!.income, 7000000);
  });

  test('replace swaps expenses and keeps the local archive state', () async {
    final firstId = await createBudget();
    await repository.createExpense(
      Expense(
        budgetId: firstId,
        name: 'Makan',
        amount: 10000,
        date: DateTime(2026, 12, 5),
      ),
    );
    // Creating a second period archives the first one.
    await repository.createBudget(
      Budget(
        title: 'Gaji Januari',
        startDate: DateTime(2027, 1, 1),
        endDate: DateTime(2027, 1, 31),
        income: 4000000,
      ),
    );

    final summary = await repository.importData(
      conflictingBackup(),
      strategy: BackupConflictStrategy.replace,
    );

    expect(summary.replaced, 1);
    expect(summary.expenses, 2);

    final replaced = await repository.getBudget(firstId);
    expect(replaced!.income, 7000000);
    expect(replaced.archived, isTrue);
    final names = (await repository.getExpenses(firstId))
        .map((expense) => expense.name)
        .toList();
    expect(names, containsAll(['Makan', 'Bensin']));
    expect(await repository.getBudgets(), hasLength(2));
  });
}
