//
//  AnalyticsScreen.swift
//  CryRec
//
//  Created by Georgia on 10/23/25.
//

import SwiftUI
import Charts

struct AnalyticsScreen: View {
    @EnvironmentObject private var store: RecordStore
    private let cal = Calendar.current

    // 你可以改窗口大小
    private let dayWindow = 30      // 最近 30 天
    private let weekWindow = 8      // 最近 8 周

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                // MARK: - 最近 30 天：每日次数
                SectionHeader("最近 \(dayWindow) 天：每日次数")
                Chart(daySeries()) { p in
                    BarMark(x: .value("Day", p.label),
                            y: .value("Count", p.count))
                }
                .frame(height: 180)

                // MARK: - 最近 30 天：每日总时长(分钟)
                SectionHeader("最近 \(dayWindow) 天：每日总时长")
                Chart(daySeries()) { p in
                    LineMark(x: .value("Day", p.label),
                             y: .value("Minutes", p.minutes))
                    PointMark(x: .value("Day", p.label),
                              y: .value("Minutes", p.minutes))
                }
                .frame(height: 180)

                // MARK: - 最近 8 周：每周统计
                SectionHeader("最近 \(weekWindow) 周：每周次数与平均时长")
                Chart(weekSeries()) { p in
                    BarMark(x: .value("Week", p.label),
                            y: .value("Count", p.count))
                    LineMark(x: .value("Week", p.label),
                             y: .value("AvgMin", p.avgMinutes))
                        .foregroundStyle(.orange)
                        .lineStyle(StrokeStyle(lineWidth: 2, dash: [4,4]))
                    PointMark(x: .value("Week", p.label),
                              y: .value("AvgMin", p.avgMinutes))
                        .foregroundStyle(.orange)
                }
                .frame(height: 220)

                // MARK: - 概览指标
                SectionHeader("概览")
                MetricsGrid(metrics: overallMetrics())

                // MARK: - Mood 分布（Top 5）
                SectionHeader("情绪分布（Top 5）")
                Chart(topMood()) { m in
                    BarMark(x: .value("Count", m.count),
                            y: .value("Mood", m.label))
                }
                .frame(height: CGFloat(max(140, topMood().count * 28)))

                // MARK: - Place 分布（Top 5）
                SectionHeader("地点分布（Top 5）")
                Chart(topPlace()) { m in
                    BarMark(x: .value("Count", m.count),
                            y: .value("Place", m.label))
                }
                .frame(height: CGFloat(max(140, topPlace().count * 28)))
            }
            .padding(16)
            BottomNavBar(active: .analytics)
                        .padding(.bottom, 8)
        }
        .navigationTitle("统计分析")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - 统计结构
    private struct DayPoint: Identifiable { let id = UUID(); let date: Date; let label: String; let count: Int; let minutes: Double }
    private struct WeekPoint: Identifiable { let id = UUID(); let label: String; let count: Int; let avgMinutes: Double }
    private struct SliceItem: Identifiable { let id = UUID(); let label: String; let count: Int }

    // MARK: - 数据聚合
    private func daySeries() -> [DayPoint] {
        let today = cal.startOfDay(for: Date())
        let start = cal.date(byAdding: .day, value: -(dayWindow-1), to: today)!
        let rangeDays = (0..<dayWindow).compactMap { cal.date(byAdding: .day, value: $0, to: start) }

        let grouped = Dictionary(grouping: store.entries) { e in cal.startOfDay(for: e.start) }
        return rangeDays.map { d in
            let items = grouped[d] ?? []
            let mins = items.reduce(0.0) { $0 + eMin($1.duration) }
            return DayPoint(date: d,
                            label: shortDay(d),
                            count: items.count,
                            minutes: mins)
        }
    }

    private func weekSeries() -> [WeekPoint] {
        // 以周日为一周的开始，如需周一改 .weekOfYear + locale
        let today = cal.startOfDay(for: Date())
        let start = cal.date(byAdding: .weekOfYear, value: -(weekWindow-1), to: today)!
        let weeks = (0..<weekWindow).compactMap { cal.date(byAdding: .weekOfYear, value: $0, to: start) }

        let grouped = Dictionary(grouping: store.entries) { e in
            cal.component(.weekOfYear, from: e.start) + 10000 * cal.component(.yearForWeekOfYear, from: e.start)
        }

        return weeks.map { wStart in
            let key = cal.component(.weekOfYear, from: wStart) + 10000 * cal.component(.yearForWeekOfYear, from: wStart)
            let items = grouped[key] ?? []
            let count = items.count
            let avgM = count == 0 ? 0 : items.reduce(0.0) { $0 + eMin($1.duration) } / Double(count)
            return WeekPoint(label: weekLabel(wStart), count: count, avgMinutes: avgM)
        }
    }

    private func topMood(limit: Int = 5) -> [SliceItem] {
        topK(store.entries.map { $0.mood }, limit: limit)
    }
    private func topPlace(limit: Int = 5) -> [SliceItem] {
        topK(store.entries.map { $0.place }, limit: limit)
    }

    private func overallMetrics() -> [(title: String, value: String, note: String?)] {
        let total = store.entries.count
        let totalMin = store.entries.reduce(0.0) { $0 + eMin($1.duration) }
        let avgMin = total == 0 ? 0 : totalMin / Double(total)
        let streak = currentStreakDays()
        return [
            ("总次数", "\(total)", nil),
            ("总时长", String(format: "%.1f 分钟", totalMin), nil),
            ("平均时长", String(format: "%.1f 分钟/次", avgMin), nil),
            ("连续天数", "\(streak) 天", "从最近向前连续记录天数")
        ]
    }

    // MARK: - 工具
    private func shortDay(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "MM/dd"; return f.string(from: d)
    }
    private func weekLabel(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "w'周'"; return f.string(from: d)
    }
    private func eMin(_ t: TimeInterval) -> Double { Double(Int(t))/60.0 }

    private func topK(_ arr: [String], limit: Int) -> [SliceItem] {
        let counts = Dictionary(arr.filter{ !$0.isEmpty }.map { ($0,1) }, uniquingKeysWith: +)
        return counts.sorted { $0.value > $1.value }
            .prefix(limit)
            .map { SliceItem(label: $0.key, count: $0.value) }
    }

    private func currentStreakDays() -> Int {
        let days = Set(store.entries.map { cal.startOfDay(for: $0.start) })
        var streak = 0
        var d = cal.startOfDay(for: Date())
        while days.contains(d) {
            streak += 1
            d = cal.date(byAdding: .day, value: -1, to: d)!
        }
        return streak
    }
}

// MARK: - 小 UI 组件
private struct SectionHeader: View {
    let title: String
    init(_ t: String) { self.title = t }
    var body: some View {
        Text(title)
            .font(.headline)
            .padding(.top, 6)
    }
}

private struct MetricsGrid: View {
    let metrics: [(title: String, value: String, note: String?)]
    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(metrics.indices, id: \.self) { i in
                VStack(alignment: .leading, spacing: 6) {
                    Text(metrics[i].title).font(.subheadline).foregroundStyle(.secondary)
                    Text(metrics[i].value).font(.title2).fontWeight(.semibold)
                    if let note = metrics[i].note {
                        Text(note).font(.footnote).foregroundStyle(.tertiary)
                    }
                }
                .padding(12)
                .background(Color.gray.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
            }
        }
    }
}
