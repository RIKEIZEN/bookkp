import Foundation
import SQLite3

class DatabaseManager {
    static let shared = DatabaseManager()
    private var db: OpaquePointer?

    private init() {
        openDatabase()
        createTable()
    }

    private func openDatabase() {
        let path = FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("bookkp.sqlite")
            .path
        guard sqlite3_open(path, &db) == SQLITE_OK else {
            print("DatabaseManager: failed to open database at \(path)")
            return
        }
    }

    private func createTable() {
        let sql = """
            CREATE TABLE IF NOT EXISTS bills (
                id       INTEGER PRIMARY KEY AUTOINCREMENT,
                amount   INTEGER NOT NULL,
                date     REAL    NOT NULL,
                category TEXT    NOT NULL
            );
        """
        sqlite3_exec(db, sql, nil, nil, nil)
    }

    // MARK: - Insert

    func insertBill(amount: Int, date: Date, category: String) -> Bool {
        let sql = "INSERT INTO bills (amount, date, category) VALUES (?, ?, ?);"
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return false }
        sqlite3_bind_int64(stmt, 1, Int64(amount))
        sqlite3_bind_double(stmt, 2, date.timeIntervalSince1970)
        sqlite3_bind_text(stmt, 3, (category as NSString).utf8String, -1, nil)
        let ok = sqlite3_step(stmt) == SQLITE_DONE
        sqlite3_finalize(stmt)
        return ok
    }

    // MARK: - Fetch (by month, with limit)

    func fetchBills(year: Int, month: Int, limit: Int) -> [Bill] {
        let (start, end) = monthRange(year: year, month: month)
        let sql = """
            SELECT id, amount, date, category FROM bills
            WHERE date >= ? AND date < ?
            ORDER BY date DESC
            LIMIT ?;
        """
        var stmt: OpaquePointer?
        var bills: [Bill] = []
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return bills }
        sqlite3_bind_double(stmt, 1, start)
        sqlite3_bind_double(stmt, 2, end)
        sqlite3_bind_int(stmt, 3, Int32(limit))
        while sqlite3_step(stmt) == SQLITE_ROW {
            bills.append(rowToBill(stmt))
        }
        sqlite3_finalize(stmt)
        return bills
    }

    func countBills(year: Int, month: Int) -> Int {
        let (start, end) = monthRange(year: year, month: month)
        let sql = "SELECT COUNT(*) FROM bills WHERE date >= ? AND date < ?;"
        var stmt: OpaquePointer?
        var count = 0
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return count }
        sqlite3_bind_double(stmt, 1, start)
        sqlite3_bind_double(stmt, 2, end)
        if sqlite3_step(stmt) == SQLITE_ROW {
            count = Int(sqlite3_column_int(stmt, 0))
        }
        sqlite3_finalize(stmt)
        return count
    }

    // MARK: - Update

    @discardableResult
    func updateBill(id: Int64, amount: Int, date: Date, category: String) -> Bool {
        let sql = "UPDATE bills SET amount = ?, date = ?, category = ? WHERE id = ?;"
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return false }
        sqlite3_bind_int64(stmt, 1, Int64(amount))
        sqlite3_bind_double(stmt, 2, date.timeIntervalSince1970)
        sqlite3_bind_text(stmt, 3, (category as NSString).utf8String, -1, nil)
        sqlite3_bind_int64(stmt, 4, id)
        let ok = sqlite3_step(stmt) == SQLITE_DONE
        sqlite3_finalize(stmt)
        return ok
    }

    // MARK: - Delete

    @discardableResult
    func deleteBill(id: Int64) -> Bool {
        let sql = "DELETE FROM bills WHERE id = ?;"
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
        comps.year  = year
        comps.month = month
        comps.day   = 1
        comps.hour  = 0; comps.minute = 0; comps.second = 0
        let cal   = Calendar.current
        let start = cal.date(from: comps)!
        let end   = cal.date(byAdding: .month, value: 1, to: start)!
        return (start.timeIntervalSince1970, end.timeIntervalSince1970)
    }

    private func rowToBill(_ stmt: OpaquePointer?) -> Bill {
        let id       = sqlite3_column_int64(stmt, 0)
        let amount   = Int(sqlite3_column_int64(stmt, 1))
        let ts       = sqlite3_column_double(stmt, 2)
        let catStr   = String(cString: sqlite3_column_text(stmt, 3))
        let category = Bill.Category(rawValue: catStr) ?? .shopping
        return Bill(id: id, amount: amount, date: Date(timeIntervalSince1970: ts), category: category)
    }
}
