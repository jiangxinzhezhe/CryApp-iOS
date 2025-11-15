//
//  CalendarScreen.swift
//  CryRec
//
//  Created by Georgia on 10/23/25.
//

import SwiftUI

struct CalendarScreen: View {
    @EnvironmentObject private var store: RecordStore

    @State private var monthAnchor = Date()                      // 当前月份的任意一天
    @State private var selectedDay = Calendar.current.startOfDay(for: Date())

    private let cal = Calendar.current
    private let weekSymbols = ["Su","Mo","Tu","We","Th","Fr","Sa"]

    var body: some View {
        VStack(spacing: 12) {
            // 今日 & 月份
            HStack {
                Text("Today").font(.headline).foregroundStyle(.secondary)
                Spacer()
                HStack(spacing: 8) {
                    Button {
                        monthAnchor = cal.date(byAdding: .month, value: -1, to: monthAnchor)!
                    } label: { Image(systemName: "chevron.left") }

                    Text(monthTitle(monthAnchor))
                        .font(.title3).fontWeight(.semibold)

                    Button {
                        monthAnchor = cal.date(byAdding: .month, value: 1, to: monthAnchor)!
                    } label: { Image(systemName: "chevron.right") }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)

            // 星期栏
            HStack {
                ForEach(weekSymbols, id: \.self) { w in
                    Text(w)
                        .font(.caption)
                        .foregroundStyle(w == "Su" ? .red : .secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 8)

            // 月网格
            let days = daysInMonth(monthAnchor)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                ForEach(days, id: \.self) { day in
                    DayCell(
                        day: day,
                        inCurrentMonth: cal.isDate(day, equalTo: monthAnchor, toGranularity: .month),
                        selected: cal.isDate(day, inSameDayAs: selectedDay),
                        count: store.count(on: day),
                        mood: store.entries(on: day).first?.mood ?? "",
                        place: store.entries(on: day).first?.place ?? ""
                    )
                    .onTapGesture { selectedDay = day }
                }
            }
            .padding(.horizontal, 8)

            Divider().padding(.top, 6)

            // 列表标题行
            HStack {
                Text("\(store.count(on: selectedDay)) records")
                    .foregroundStyle(.secondary)
                Spacer()
                NavigationLink("+ Record") {
                    CalendarQuickStartWrapper()
                }
                .font(.subheadline)
            }
            .padding(.horizontal, 16)

            // 当天记录列表
            List(store.entries(on: selectedDay), id: \.id) { e in
                VStack(spacing: 6) {
                    HStack(alignment: .top) {
                        Text(e.mood.isEmpty ? "🙂" : e.mood).font(.title2)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Time: \(fmtHMS(e.duration))").foregroundStyle(.secondary)
                            Text(timeOfDay(e.start)).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(placeEmoji(e.place)).font(.title3)
                    }
                    Divider()
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 4, trailing: 16))
            }
            .listStyle(.plain)
            // iOS 17+ 让列表底部留出空间，避免与底栏贴太近
            .contentMargins(.bottom, 72)
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        BottomNavBar(active: .calendar)
                    .padding(.bottom, 8)
    }


    // MARK: - 小工具
    private func monthTitle(_ date: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "MMM yyyy"
        return f.string(from: date)
    }
    private func daysInMonth(_ date: Date) -> [Date] {
        // 生成包含前后占位日，保证从周日开始对齐的网格
        let start = cal.date(from: cal.dateComponents([.year,.month], from: date))!
        let range = cal.range(of: .day, in: .month, for: start)!
        let firstWeekday = cal.component(.weekday, from: start) // 1=Sun
        var days: [Date] = []
        for i in 0..<(firstWeekday-1) { // 月前占位
            days.append(cal.date(byAdding: .day, value: i-(firstWeekday-1), to: start)!)
        }
        for d in range { // 本月
            days.append(cal.date(byAdding: .day, value: d-1, to: start)!)
        }
        while days.count % 7 != 0 { days.append(days.last!.addingTimeInterval(86400)) } // 尾部补齐
        return days
    }
    private func fmtHMS(_ t: TimeInterval) -> String {
        let s = Int(t), h=s/3600, m=(s%3600)/60, ss=s%60
        return h>0 ? String(format:"%d:%02d:%02d",h,m,ss) : String(format:"%02d:%02d",m,ss)
    }
    private func timeOfDay(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "HH:mm"; return f.string(from: d)
    }
    private func placeEmoji(_ place: String) -> String {
        switch place { case "Home": return "🏠"
        case "Workplace": return "🏢"
        case "Transit": return "🚇"
        case "Outdoor": return "🌳"
        default: return "🏠" }
    }
}

// 单个网格日
private struct DayCell: View {
    let day: Date
    let inCurrentMonth: Bool
    let selected: Bool
    let count: Int
    let mood: String
    let place: String

    var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(Calendar.current.component(.day, from: day))")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(inCurrentMonth ? .secondary : .tertiary)
                HStack(spacing: 4) {
                    if !mood.isEmpty { Text(mood) }
                    if count > 0 {
                        Text("\(count)")
                            .font(.system(size: 11, weight: .semibold))
                            .padding(.horizontal, 5).padding(.vertical, 1)
                            .background(Color.blue.opacity(0.15), in: Capsule())
                    }
                    if !place.isEmpty { Text(place == "Home" ? "🏠" : place == "Workplace" ? "🏢" : place == "Outdoor" ? "🌳" : "🚇") }
                    Spacer(minLength: 0)
                }
            }
            .padding(6)
            .frame(height: 52)
            .background(Color.gray.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10).stroke(selected ? Color.blue : .clear, lineWidth: 2)
            )
        }


}


// 从日历页快速开始一次记录（可选）
private struct CalendarQuickStartWrapper: View {
    @EnvironmentObject private var loc: LocationManager
    @EnvironmentObject private var store: RecordStore
    @State private var goSession = true            // 一进来就push到 Session
    var body: some View {
        StartScreen() // 借用 StartScreen 的外观（也可以只放一个空壳）
            .navigationDestination(isPresented: $goSession) {
                SessionScreen(goSession: $goSession)
            }
    }
}
