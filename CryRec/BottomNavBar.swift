//
//  BottomNavBar.swift
//  CryRec
//
//  Created by Georgia on 10/23/25.
//

import SwiftUI

/// 底部 5 个圆圈的统一组件
struct BottomNavBar: View {
    enum Tab { case home, calendar, map, analytics, settings }

    let active: Tab   // 当前高亮的 tab

    var body: some View {
        HStack(spacing: 16) {
            // ① Home（StartScreen）
            navItem(.home, system: "house.fill") {
                StartScreen()
            }

            // ② Calendar
            navItem(.calendar, system: "calendar") {
                CalendarScreen()
            }

            // ③ Map
            navItem(.map, system: "globe.americas.fill") {
                MapScreen()
            }

            // ④ Analytics
            navItem(.analytics, system: "chart.bar.xaxis") {
                AnalyticsScreen()
            }

            // ⑤ Settings（占位，可换成你的设置页面）
            navItem(.settings, system: "gearshape") {
                Text("Settings (WIP)")
                    .navigationTitle("Settings")
                    .navigationBarTitleDisplayMode(.inline)
            }
        }
        .padding(.vertical, 8)
    }

    @ViewBuilder
    private func navItem<Destination: View>(_ tab: Tab, system: String, @ViewBuilder dest: () -> Destination) -> some View {
        let isActive = (tab == active)
        NavigationLink {
            // 已经在当前 tab：也可以允许点了再 push 一次；若不想重复 push，可禁用：
            // if isActive { EmptyView() } else { dest() }
            dest()
        } label: {
            Circle()
                .fill(isActive ? Color.blue.opacity(0.30) : Color.gray.opacity(0.18))
                .frame(width: 42, height: 42)
                .overlay(
                    Image(systemName: system)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                )
        }
        .buttonStyle(.plain)
        .disabled(isActive) // 不想重复 push：禁用当前项
    }
}
