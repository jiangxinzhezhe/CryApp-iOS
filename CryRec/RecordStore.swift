// RecordStore.swift
// CryRec

import Foundation
import CoreLocation

// ✅ 唯一的、权威的 RecordEntry 定义（Equatable 让 onChange(of:) 能用）
struct RecordEntry: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var start: Date = Date()
    var duration: TimeInterval = 0
    var mood: String = ""
    var reason: String = ""
    var place: String = ""
    var comments: String = ""
    var latitude: Double?
    var longitude: Double?
}

final class RecordStore: ObservableObject {
    @Published var entries: [RecordEntry] = []

    // 文档目录 /records.json
    private let fileURL: URL = {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return dir.appendingPathComponent("records.json")
    }()

    init() {
        load()
    }

    // MARK: - CRUD
    func add(_ e: RecordEntry) {
        entries.append(e)
        save()
    }

    func remove(id: UUID) {
        entries.removeAll { $0.id == id }
        save()
    }

    func update(_ e: RecordEntry) {
        if let idx = entries.firstIndex(where: { $0.id == e.id }) {
            entries[idx] = e
            save()
        }
    }

    // 查询：按天
    func entries(on day: Date) -> [RecordEntry] {
        let cal = Calendar.current
        return entries.filter { cal.isDate($0.start, inSameDayAs: day) }
            .sorted { $0.start > $1.start }
    }

    func count(on day: Date) -> Int {
        entries(on: day).count
    }

    // MARK: - Persistence
    private func save() {
        do {
            let data = try JSONEncoder().encode(entries)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("Save error:", error)
        }
    }

    private func load() {
        do {
            let data = try Data(contentsOf: fileURL)
            // ✅ 明确类型，避免 “ambiguous” 报错
            let decoded = try JSONDecoder().decode([RecordEntry].self, from: data)
            self.entries = decoded
        } catch {
            // 首次运行无文件很正常
            self.entries = []
        }
    }
}
