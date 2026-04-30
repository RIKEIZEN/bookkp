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

    func fetchAllBills() -> [Bill] {
        let sql = "SELECT id, amount, date, category FROM bills ORDER BY date DESC;"
        var stmt: OpaquePointer?
        var bills: [Bill] = []
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return bills }
        while sqlite3_step(stmt) == SQLITE_ROW {
            let id       = sqlite3_column_int64(stmt, 0)
            let amount   = Int(sqlite3_column_int64(stmt, 1))
            let ts       = sqlite3_column_double(stmt, 2)
            let catStr   = String(cString: sqlite3_column_text(stmt, 3))
            let category = Bill.Category(rawValue: catStr) ?? .shopping
            bills.append(Bill(id: id, amount: amount, date: Date(timeIntervalSince1970: ts), category: category))
        }
        sqlite3_finalize(stmt)
        return bills
    }
}
