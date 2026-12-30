import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  static const _fileName = 'medico.db';
  static const _version = 5;

  static Future<Database> open() async {
    final path = p.join(await getDatabasesPath(), _fileName);

    return openDatabase(
      path,
      version: _version,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _create,
      onUpgrade: _upgrade,
    );
  }

  static Future<void> _create(Database db, int version) async {
    await _createTables(db);
  }

  static Future<void> _upgrade(
      Database db,
      int oldVersion,
      int newVersion,
      ) async {
    // This is a development reset. Old data is intentionally discarded.
    await db.execute('DROP TABLE IF EXISTS sale_items');
    await db.execute('DROP TABLE IF EXISTS stock_movements');
    await db.execute('DROP TABLE IF EXISTS medicine_strips');
    await db.execute('DROP TABLE IF EXISTS batches');
    await db.execute('DROP TABLE IF EXISTS patients');
    await db.execute('DROP TABLE IF EXISTS sales');
    await db.execute('DROP TABLE IF EXISTS medicine_items');
    await db.execute('DROP TABLE IF EXISTS medicines');

    await _createTables(db);
  }

  static Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE medicines (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL COLLATE NOCASE,
        company TEXT NOT NULL COLLATE NOCASE,
        category TEXT NOT NULL,
        medicine_type TEXT NOT NULL DEFAULT 'Other',
        purchase_price_paise INTEGER NOT NULL DEFAULT 0,
        selling_price_paise INTEGER NOT NULL DEFAULT 0,
        total_quantity INTEGER NOT NULL DEFAULT 0
          CHECK (total_quantity >= 0),
        UNIQUE (name, company)
      )
    ''');

    await db.execute('''
      CREATE TABLE medicine_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        med_id INTEGER NOT NULL,
        med_name TEXT NOT NULL,
        batch_id TEXT NOT NULL,
        purchased_date TEXT NOT NULL,
        expiry_date TEXT NOT NULL,
        purchased_quantity INTEGER NOT NULL
          CHECK (purchased_quantity > 0),
        available_quantity INTEGER NOT NULL
          CHECK (available_quantity >= 0),
        strip_ids TEXT NOT NULL,
        buy_price_paise INTEGER NOT NULL DEFAULT 0,
        sell_price_paise INTEGER NOT NULL DEFAULT 0,

        FOREIGN KEY (med_id) REFERENCES medicines(id),
        UNIQUE (med_id, batch_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE sales (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_name TEXT NOT NULL,
        age INTEGER NOT NULL,
        phone TEXT NOT NULL,
        address TEXT,
        sale_date TEXT NOT NULL,
        medicines_json TEXT NOT NULL,
        total_amount_paise INTEGER NOT NULL
          CHECK (total_amount_paise >= 0)
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_medicine_items_med_id
      ON medicine_items(med_id)
    ''');

    await db.execute('''
      CREATE INDEX idx_medicine_items_expiry
      ON medicine_items(expiry_date)
    ''');

    await db.execute('''
      CREATE INDEX idx_medicine_items_batch
      ON medicine_items(batch_id)
    ''');

    await db.execute('''
      CREATE INDEX idx_sales_sale_date
      ON sales(sale_date)
    ''');
  }
}