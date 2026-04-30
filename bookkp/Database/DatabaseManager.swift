import Foundation
import SQLite3

class DatabaseManager {
    static let shared = DatabaseManager()
    private var db: OpaquePointer?

    private init() {
        openDatabase()
        createTables()
        migrateIfNeeded()
        seedDefaultCategories()
    }

    private func openDatabase() {
        let path = FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("bookkp.sqlite")
            .path
        guard sqlite3_open(path, &db) == SQLITE_OK else {
            print("DatabaseManager: failed to open \(path)")
            return
        }
    }

    private func createTables() {
        let billsSQL = """
            CREATE TABLE IF NOT EXISTS bills (
                id       INTEGER PRIMARY KEY AUTOINCREMENT,
                amount   INTEGER NOT NULL,
                date     REAL    NOT NULL,
                category TEXT    NOT NULL,
                note     TEXT    NOT NULL DEFAULT ''
            );
        """
        let categoriesSQL = """
            CREATE TABLE IF NOT EXISTS categories (
                id   INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL UNIQUE
            );
        """
        sqlite3_exec(db, billsSQL, nil, nil, nil)
        sqlite3_exec(db, categoriesSQL, nil, nil, nil)
    }

    // 为旧数据库添加 note 列（如已存在则跳过）
    private func migrateIfNeeded() {
        var stmt: OpaquePointer?
        if sqlite3_prepare_v2(db, "SELECT note FROM bills LIMIT 1;", -1, &stmt, nil) != SQLITE_OK {
            sqlite3_exec(db, "ALTER TABLE bills ADD COLUMN note TEXT NOT NULL DEFAULT '';", nil, nil, nil)
        }
        sqlite3_finalize(stmt)
    }

    private func seedDefaultCategories() {
        let count = scalar("SELECT COUNT(*) FROM categories;")
        guard count == 0 else { return }
        let defaults = ["食物", "住房", "出行", "基础设施", "服装", "购物"]
        for name in defaults { insertCategory(name: name) }
    }

    // MARK: - Bills: Insert

    @discardableResult
    func insertBill(amount: Int, date: Date, category: String, note: String) -> Bool {
        let sql = "INSERT INTO bills (amount, date, category, note) VALUES (?, ?, ?, ?);"
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return false }
        sqlite3_bind_int64(stmt, 1, Int64(amount))
        sqlite3_bind_double(stmt, 2, date.timeIntervalSince1970)
        sqlite3_bind_text(stmt, 3, (category as NSString).utf8String, -1, nil)
        sqlite3_bind_text(stmt, 4, (note as NSString).utf8String, -1, nil)
        let ok = sqlite3_step(stmt) == SQLITE_DONE
        sqlite3_finalize(stmt)
        return ok
    }

    // MARK: - Bills: Fetch by month

    func fetchBills(year: Int, month: Int, limit: Int) -> [Bill] {
        let (start, end) = monthRange(year: year, month: month)
        let sql = """
            SELECT id, amount, date, category, note FROM bills
            WHERE date >= ? AND date < ?
            ORDER BY date DESC LIMIT ?;
        """
        var stmt: OpaquePointer?
        var result: [Bill] = []
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return result }
        sqlite3_bind_double(stmt, 1, start)
        sqlite3_bind_double(stmt, 2, end)
        sqlite3_bind_int(stmt, 3, Int32(limit))
        while sqlite3_step(stmt) == SQLITE_ROW { result.append(rowToBill(stmt)) }
        sqlite3_finalize(stmt)
        return result
    }

    func countBills(year: Int, month: Int) -> Int {
        let (start, end) = monthRange(year: year, month: month)
        return Int(scalar("SELECT COUNT(*) FROM bills WHERE date >= \(start) AND date < \(end);"))
    }

    // MARK: - Bills: Update / Delete

    @discardableResult
    func updateBill(id: Int64, amount: Int, date: Date, category: String, note: String) -> Bool {
        let sql = "UPDATE bills SET amount=?, date=?, category=?, note=? WHERE id=?;"
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return false }
        sqlite3_bind_int64(stmt, 1, Int64(amount))
        sqlite3_bind_double(stmt, 2, date.timeIntervalSince1970)
        sqlite3_bind_text(stmt, 3, (category as NSString).utf8String, -1, nil)
        sqlite3_bind_text(stmt, 4, (note as NSString).utf8String, -1, nil)
        sqlite3_bind_int64(stmt, 5, id)
        let ok = sqlite3_step(stmt) == SQLITE_DONE
        sqlite3_finalize(stmt)
        return ok
    }

    @discardableResult
    func deleteBill(id: Int64) -> Bool {
        let sql = "DELETE FROM bills WHERE id=?;"
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return false }
        sqlite3_bind_int64(stmt, 1, id)
        let ok = sqlite3_step(stmt) == SQLITE_DONE
        sqlite3_finalize(stmt)
        return ok
    }

    // MARK: - Categories: Fetch

    func fetchCategories() -> [Category] {
        let sql = """
            SELECT c.id, c.name,
                   (SELECT COUNT(*) FROM bills b WHERE b.category = c.name) AS cnt
            FROM categories c ORDER BY c.id ASC;
        """
        var stmt: OpaquePointer?
        var result: [Category] = []
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return result }
        while sqlite3_step(stmt) == SQLITE_ROW {
            let id    = sqlite3_column_int64(stmt, 0)
            let name  = String(cString: sqlite3_column_text(stmt, 1))
            let count = Int(sqlite3_column_int(stmt, 2))
            result.append(Category(id: id, name: name, billCount: count))
        }
        sqlite3_finalize(stmt)
        return result
    }

    func fetchCategoryNames() -> [String] {
        fetchCategories().map { $0.name }
    }

    // MARK: - Categories: Insert / Update / Delete

    @discardableResult
    func insertCategory(name: String) -> Bool {
        let sql = "INSERT OR IGNORE INTO categories (name) VALUES (?);"
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return false }
        sqlite3_bind_text(stmt, 1, (name as NSString).utf8String, -1, nil)
        let ok = sqlite3_step(stmt) == SQLITE_DONE
        sqlite3_finalize(stmt)
        return ok
    }

    @discardableResult
    func updateCategory(id: Int64, newName: String) -> Bool {
        var oldName = ""
        if let stmt = prepare("SELECT name FROM categories WHERE id=\(id);") {
            if sqlite3_step(stmt) == SQLITE_ROW {
                oldName = String(cString: sqlite3_column_text(stmt, 0))
            }
            sqlite3_finalize(stmt)
        }
        let sql = "UPDATE categories SET name=? WHERE id=?;"
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return false }
        sqlite3_bind_text(stmt, 1, (newName as NSString).utf8String, -1, nil)
        sqlite3_bind_int64(stmt, 2, id)
        let ok = sqlite3_step(stmt) == SQLITE_DONE
        sqlite3_finalize(stmt)
        if ok && !oldName.isEmpty {
            let billSQL = "UPDATE bills SET category=? WHERE category=?;"
            var bStmt: OpaquePointer?
            if sqlite3_prepare_v2(db, billSQL, -1, &bStmt, nil) == SQLITE_OK {
                sqlite3_bind_text(bStmt, 1, (newName as NSString).utf8String, -1, nil)
                sqlite3_bind_text(bStmt, 2, (oldName as NSString).utf8String, -1, nil)
                sqlite3_step(bStmt)
                sqlite3_finalize(bStmt)
            }
        }
        return ok
    }

    @discardableResult
    func deleteCategory(id: Int64) -> Bool {
        let sql = "DELETE FROM categories WHERE id=?;"
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return false }
        sqlite3_bind_int64(stmt, 1, id)
        let ok = sqlite3_step(stmt) == SQLITE_DONE
        sqlite3_finalize(stmt)
        return ok
    }

    // MARK: - Helpers

    private func monthRange(year: Int, month: Int) -> (Double, Double) {
        var comps = DateComponents()
        comps.year = year; comps.month = month; comps.day = 1
        comps.hour = 0; comps.minute = 0; comps.second = 0
        let cal   = Calendar.current
        let start = cal.date(from: comps)!
        let end   = cal.date(byAdding: .month, value: 1, to: start)!
        return (start.timeIntervalSince1970, end.timeIntervalSince1970)
    }

    private func rowToBill(_ stmt: OpaquePointer?) -> Bill {
        let id       = sqlite3_column_int64(stmt, 0)
        let amount   = Int(sqlite3_column_int64(stmt, 1))
        let ts       = sqlite3_column_double(stmt, 2)
        let category = String(cString: sqlite3_column_text(stmt, 3))
        let note     = sqlite3_column_text(stmt, 4).map { String(cString: $0) } ?? ""
        return Bill(id: id, amount: amount, date: Date(timeIntervalSince1970: ts), category: category, note: note)
    }

    private func scalar(_ sql: String) -> Int64 {
        guard let stmt = prepare(sql) else { return 0 }
        let val = sqlite3_step(stmt) == SQLITE_ROW ? sqlite3_column_int64(stmt, 0) : 0
        sqlite3_finalize(stmt)
        return val
    }

    private func prepare(_ sql: String) -> OpaquePointer? {
        var stmt: OpaquePointer?
        return sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK ? stmt : nil
    }
}
