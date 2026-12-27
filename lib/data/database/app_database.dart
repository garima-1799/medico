import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Opens the local database and creates the schema.
///
/// Quantities are whole strips. Money is stored as integer paise so that
/// bill totals never pick up floating point errors.
class AppDatabase {
  static const _fileName = 'medico.db';
  static const _version = 2;

  static Future<Database> open() async {
    final path = p.join(await getDatabasesPath(), _fileName);
    return openDatabase(
      path,
      version: _version,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _create,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE stock_movements '
                'ADD COLUMN unit_cost_paise INTEGER',
          );
        }
      },
    );
  }

  static Future<void> _create(Database db, int version) async {
    final batch = db.batch();

    batch.execute('''
      CREATE TABLE medicines (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL COLLATE NOCASE,
        company TEXT NOT NULL COLLATE NOCASE,
        category TEXT NOT NULL,
        low_stock_level INTEGER NOT NULL DEFAULT 30,
        UNIQUE (name, company)
      )
    ''');

    batch.execute('''
      CREATE TABLE batches (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        medicine_id INTEGER NOT NULL REFERENCES medicines (id),
        batch_no TEXT NOT NULL,
        expiry_date TEXT NOT NULL,
        qty_strips INTEGER NOT NULL CHECK (qty_strips >= 0),
        buy_price_paise INTEGER NOT NULL,
        sell_price_paise INTEGER NOT NULL,
        UNIQUE (medicine_id, batch_no, expiry_date)
      )
    ''');

    batch.execute('''
      CREATE TABLE patients (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        age INTEGER NOT NULL,
        phone TEXT NOT NULL,
        address TEXT
      )
    ''');
    // Not unique: family members often share a phone number.
    batch.execute('CREATE INDEX idx_patients_phone ON patients (phone)');

    batch.execute('''
      CREATE TABLE sales (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        patient_id INTEGER NOT NULL REFERENCES patients (id),
        date_time TEXT NOT NULL,
        total_paise INTEGER NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE sale_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sale_id INTEGER NOT NULL REFERENCES sales (id),
        batch_id INTEGER NOT NULL REFERENCES batches (id),
        qty_strips INTEGER NOT NULL CHECK (qty_strips > 0),
        unit_price_paise INTEGER NOT NULL
      )
    ''');

    batch.execute('''
     CREATE TABLE stock_movements (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  batch_id INTEGER NOT NULL REFERENCES batches (id),
  type TEXT NOT NULL,
  qty_change INTEGER NOT NULL,
  date_time TEXT NOT NULL,
  note TEXT,
  unit_cost_paise INTEGER
)
    ''');

    await batch.commit(noResult: true);
  }
}
