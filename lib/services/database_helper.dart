import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/expense_model.dart';
import '../models/account_model.dart';
import '../models/income_model.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('hepfinans.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    // Versiyonu 3 olarak tutuyoruz, şemalarımızı eşitledik
    return await openDatabase(
      path,
      version: 3,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  // Sıfırdan kurulurken tüm tabloları EKSİKSİZ oluşturur
  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        category TEXT NOT NULL,
        accountId INTEGER NOT NULL -- Hatanın çözümü için bu satır eklendi!
      )
    ''');

    await db.execute('''
      CREATE TABLE accounts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        balance REAL NOT NULL,
        cardLimit REAL
      )
    ''');

    await db.execute('''
      CREATE TABLE incomes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        category TEXT NOT NULL,
        accountId INTEGER NOT NULL,
        isRecurring INTEGER NOT NULL,
        recurringDay INTEGER NOT NULL,
        lastProcessedMonth INTEGER DEFAULT 0
      )
    ''');
  }

  // Eski versiyondan gelen kullanıcıların tablolarını bozmadan günceller
  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE incomes (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          title TEXT NOT NULL,
          amount REAL NOT NULL,
          date TEXT NOT NULL,
          category TEXT NOT NULL,
          accountId INTEGER NOT NULL,
          isRecurring INTEGER NOT NULL,
          recurringDay INTEGER NOT NULL,
          lastProcessedMonth INTEGER DEFAULT 0
        )
      ''');
    }

    if (oldVersion < 3) {
      // İleride geçiş yapacak eski kullanıcılar için expenses tablosuna accountId ekleme koruması
      try {
        await db.execute(
          'ALTER TABLE expenses ADD COLUMN accountId INTEGER NOT NULL DEFAULT 1',
        );
      } catch (_) {}

      try {
        await db.execute(
          'ALTER TABLE incomes ADD COLUMN lastProcessedMonth INTEGER DEFAULT 0',
        );
      } catch (_) {}
    }
  }

  // ==========================================
  // GELİR (INCOME) CRUD VE OTOMASYON FONKSİYONLARI
  // ==========================================

  Future<int> insertIncome(Income income) async {
    final db = await database;
    int id = 0;

    await db.transaction((txn) async {
      final simdi = DateTime.now();
      final bugun = simdi.day;
      final buAy = simdi.month;

      bool hemenYansisinMi = false;
      int initialProcessedMonth = 0;

      if (income.isRecurring == 0) {
        hemenYansisinMi = true;
      } else if (income.isRecurring == 1) {
        if (income.recurringDay == bugun) {
          hemenYansisinMi = true;
          initialProcessedMonth = buAy;
        } else if (income.recurringDay < bugun) {
          initialProcessedMonth = buAy;
        } else {
          initialProcessedMonth = 0;
        }
      }

      final incomeMap = income.toMap();
      incomeMap['lastProcessedMonth'] = initialProcessedMonth;

      id = await txn.insert('incomes', incomeMap);

      if (hemenYansisinMi) {
        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance + ? WHERE id = ?',
          [income.amount, income.accountId],
        );
      }
    });

    return id;
  }

  Future<void> checkAndProcessRecurringIncomes() async {
    final db = await database;
    final simdi = DateTime.now();
    final bugun = simdi.day;
    final buAy = simdi.month;

    final List<Map<String, dynamic>> pendingIncomes = await db.query(
      'incomes',
      where:
          'isRecurring = 1 AND recurringDay <= ? AND lastProcessedMonth != ?',
      whereArgs: [bugun, buAy],
    );

    if (pendingIncomes.isEmpty) return;

    await db.transaction((txn) async {
      for (var row in pendingIncomes) {
        final id = row['id'] as int;
        final amount = row['amount'] as double;
        final accountId = row['accountId'] as int;

        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance + ? WHERE id = ?',
          [amount, accountId],
        );

        await txn.rawUpdate(
          'UPDATE incomes SET lastProcessedMonth = ? WHERE id = ?',
          [buAy, id],
        );
      }
    });
  }

  Future<List<Income>> getIncomes() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'incomes',
      orderBy: 'date DESC',
    );
    return List.generate(maps.length, (i) => Income.fromMap(maps[i]));
  }

  Future<int> deleteIncome(int id) async {
    final db = await database;
    int result = 0;

    final List<Map<String, dynamic>> maps = await db.query(
      'incomes',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      final map = maps.first;
      final income = Income.fromMap(map);
      final buAy = DateTime.now().month;
      final lastProcessedMonth = map['lastProcessedMonth'] as int? ?? 0;

      await db.transaction((txn) async {
        result = await txn.delete('incomes', where: 'id = ?', whereArgs: [id]);

        if (income.isRecurring == 0 ||
            (income.isRecurring == 1 && lastProcessedMonth == buAy)) {
          await txn.rawUpdate(
            'UPDATE accounts SET balance = balance - ? WHERE id = ?',
            [income.amount, income.accountId],
          );
        }
      });
    }
    return result;
  }

  // ==========================================
  // HARCAMA (EXPENSE) CRUD VE HESAP SENKRONİZASYONU
  // ==========================================

  Future<int> createExpense(Expense expense) async {
    final db = await database;
    int id = 0;

    await db.transaction((txn) async {
      // Artık 'expenses' tablomuzda accountId kolonu garantilendi!
      id = await txn.insert('expenses', expense.toMap());

      await txn.rawUpdate(
        'UPDATE accounts SET balance = balance - ? WHERE id = ?',
        [expense.amount, expense.accountId],
      );
    });

    return id;
  }

  Future<List<Expense>> readAllExpenses() async {
    final db = await database;
    final result = await db.query('expenses', orderBy: 'date DESC');
    return result.map((json) => Expense.fromMap(json)).toList();
  }

  Future<int> deleteExpense(int id) async {
    final db = await database;
    int result = 0;

    final List<Map<String, dynamic>> maps = await db.query(
      'expenses',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      final expense = Expense.fromMap(maps.first);

      await db.transaction((txn) async {
        result = await txn.delete('expenses', where: 'id = ?', whereArgs: [id]);

        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance + ? WHERE id = ?',
          [expense.amount, expense.accountId],
        );
      });
    }
    return result;
  }

  Future<int> updateExpense(Expense newExpense) async {
    final db = await database;
    int result = 0;

    final List<Map<String, dynamic>> maps = await db.query(
      'expenses',
      where: 'id = ?',
      whereArgs: [newExpense.id],
    );

    if (maps.isNotEmpty) {
      final oldExpense = Expense.fromMap(maps.first);
      final oldAmount = oldExpense.amount;
      final newAmount = newExpense.amount;

      await db.transaction((txn) async {
        result = await txn.update(
          'expenses',
          newExpense.toMap(),
          where: 'id = ?',
          whereArgs: [newExpense.id],
        );

        final bakiyeFarki = newAmount - oldAmount;
        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance - ? WHERE id = ?',
          [bakiyeFarki, newExpense.accountId],
        );
      });
    }
    return result;
  }

  // ==========================================
  // HESAPLAR (ACCOUNT) İÇİN CRUD FONKSİYONLARI
  // ==========================================

  Future<int> insertAccount(Account account) async {
    final db = await database;
    return await db.insert('accounts', account.toMap());
  }

  Future<List<Account>> getAccounts() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('accounts');
    return List.generate(maps.length, (i) => Account.fromMap(maps[i]));
  }

  Future<int> updateAccount(Account account) async {
    final db = await database;
    return await db.update(
      'accounts',
      account.toMap(),
      where: 'id = ?',
      whereArgs: [account.id],
    );
  }

  Future<int> deleteAccount(int id) async {
    final db = await database;
    return await db.delete('accounts', where: 'id = ?', whereArgs: [id]);
  }

  Future<bool> transferMoney(
    int fromAccountId,
    int toAccountId,
    double amount,
  ) async {
    final db = await database;
    try {
      await db.transaction((txn) async {
        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance - ? WHERE id = ?',
          [amount, fromAccountId],
        );
        await txn.rawUpdate(
          'UPDATE accounts SET balance = balance + ? WHERE id = ?',
          [amount, toAccountId],
        );
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
