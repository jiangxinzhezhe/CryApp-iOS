//
//  ContentView.swift
//  CryRec
//
//  Updated: add SessionScreen (timer), LocationManager, and one-time backend post
//

import SwiftUI
import CoreLocation

// MARK: - 首屏：静态圆 + START，点后进入计时页
struct StartScreen: View {
    @EnvironmentObject private var store: RecordStore
    @EnvironmentObject private var loc: LocationManager
    @State private var goSession = false
    @State private var goCalendar = false


    var body: some View {
        VStack(spacing: 28) {
            Spacer()
            Circle()
                .fill(Color.cyan.opacity(0.9))
                .frame(width: 220, height: 220)
                .overlay { Circle().stroke(Color.white.opacity(0.65), lineWidth: 2) }
                .shadow(radius: 18, y: 8)
            Spacer()
            
            Button {
                _ = loc.ensureAuthorization()   // 请求定位
                goSession = true   // 跳到计时页
            } label: {
                Text("START")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .kerning(1.5)
                    .padding(.vertical, 14)
                    .padding(.horizontal, 46)
                    .background(RoundedRectangle(cornerRadius: 28).fill(Color(red: 0.60, green: 0.72, blue: 1)))
                    .foregroundStyle(.white)
                    .shadow(radius: 6, y: 3)
            }
            .buttonStyle(.plain)
            Spacer().frame(height: 40)
            
            // 底部 5 个圆形图标
            BottomNavBar(active: .home)      // StartScreen 用 .home
                .padding(.bottom, 8)

            .padding(.bottom, 20)
            
            }
            .padding(.horizontal, 24)
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                _ = loc.ensureAuthorization()
            }
            .navigationDestination(isPresented: $goSession) {
                    SessionScreen(goSession: $goSession)        // 传下 Binding
            }
            .navigationDestination(isPresented: $goCalendar) {
                CalendarScreen()
            }

        }
}

// MARK: - 第二页：计时 + 一次性上报后端 (时间戳 + 坐标)
struct SessionScreen: View {
    @EnvironmentObject private var loc: LocationManager
    @EnvironmentObject private var store: RecordStore
    @Environment(\.dismiss) private var dismiss

    @Binding var goSession: Bool

    @State private var startTime = Date()
    @State private var elapsedSec = 0
    @State private var counting = true
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    @State private var goRecord = false

    // 定位权限弹窗
    @State private var showLocationAlert = false

    var body: some View {
        VStack(spacing: 28) {
            Spacer()

            Circle()
                .fill(Color.cyan.opacity(0.9))
                .frame(width: 220, height: 220)
                .overlay { Circle().stroke(Color.white.opacity(0.65), lineWidth: 2) }
                .shadow(radius: 18, y: 8)

            // 计时显示
            Text(timeString(from: elapsedSec))
                .font(.system(size: 22, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .padding(.top, 12)

            Button(action: mainButtonTapped) {
                Text(counting ? "Finished" : "START")
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                    .padding(.horizontal, 32)
                    .padding(.vertical, 16)
                    .frame(maxWidth: 260)
                    .foregroundStyle(.white)
                    .background(Capsule().fill(Color.blue.opacity(0.85)).shadow(radius: 10, y: 4))
            }
            .padding(.top, 12)

            Text("Just don’t want to record this time")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.top, 8)

            Spacer()
        }
        .padding(.horizontal, 24)
        .onReceive(ticker) { _ in
            if counting { elapsedSec += 1 }
        }

        // 自动请求定位权限
        .onAppear {
            let ok = loc.ensureAuthorization()
            if !ok { showLocationAlert = true }
        }
        
        .task {
            _ = loc.ensureAuthorization()
        }

        // 授权状态变化时：只有在“已被拒”才显示自定义 Alert
        .onChange(of: loc.status) { oldValue, newValue in
            if newValue == .denied || newValue == .restricted {
                showLocationAlert = true
            }
        }


        // 定位权限弹窗
        .alert("需要定位权限", isPresented: $showLocationAlert) {
            Button("去设置") { loc.openAppSettings() }
            Button("以后再说", role: .cancel) { }
        } message: {
            Text("开启“使用App时”定位，用于记录每次记录的地点。")
        }
        .navigationDestination(isPresented: $goRecord) {
                    RecordScreen(
                        entry: .init(start: startTime,
                                     duration: TimeInterval(elapsedSec)),
                        onSave: { saved in
                            store.add(saved)        // 持久化
                            goRecord = false        // 关闭记录页
                            goSession = false       // 回到首屏
                        },
                        onDiscard: {
                            goRecord = false
                            goSession = false
                        }
                    )
                }
    }

    private func mainButtonTapped() {
        if counting {
            // 计时中 → 点击就是 Finished：先停表，再去记录页
            counting = false
            goRecord = true          // 关键：打开记录页
        } else {
            // 未开始（或已停止）→ 重新开始
            startTime = Date()
            elapsedSec = 0
            counting = true
            _ = loc.ensureAuthorization()
        }
    }


    private func timeString(from sec: Int) -> String {
        let h = sec / 3600
        let m = (sec % 3600) / 60
        let s = sec % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s)
                     : String(format: "%02d:%02d", m, s)
    }
}


// 简单“波浪圆”形状，让外观更接近线框的水滴边
fileprivate struct BubbleShape: Shape {
    func path(in rect: CGRect) -> Path {
        let waves = 12
        let r = min(rect.width, rect.height) / 2
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let amplitude: CGFloat = r * 0.12

        var path = Path()
        let steps = 360
        for i in 0...steps {
            let angle = CGFloat(i) * .pi / 180
            let wave = sin(CGFloat(waves) * angle) * amplitude
            let radius = r + wave
            let x = center.x + radius * cos(angle)
            let y = center.y + radius * sin(angle)
            if i == 0 { path.move(to: CGPoint(x: x, y: y)) }
            else { path.addLine(to: CGPoint(x: x, y: y)) }
        }
        path.closeSubpath()
        return path
    }

}


// MARK: - 定位
final class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var lastKnownLocation: CLLocation?
    @Published var status: CLAuthorizationStatus = .notDetermined

    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    /// 进入页面时调用：首次弹系统授权；已授权开始更新；拒绝/受限返回 false（UI 决定是否提示）
    @discardableResult
    func ensureAuthorization() -> Bool {
        switch manager.authorizationStatus {
        case .notDetermined:
            DispatchQueue.main.async {
                self.manager.requestWhenInUseAuthorization()
            }
            return true
        case .authorizedWhenInUse, .authorizedAlways:
            manager.startUpdatingLocation()
            return true
        case .denied, .restricted:
            return false
        @unknown default:
            return false
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        status = manager.authorizationStatus
        print("🔍 Status:", status.rawValue)
        if status == .authorizedWhenInUse || status == .authorizedAlways {
            manager.startUpdatingLocation()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        lastKnownLocation = locations.last
        if let l = lastKnownLocation {
            print("✅ Location updated:", l.coordinate.latitude, l.coordinate.longitude)
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("❌ Location error:", error.localizedDescription)
    }

    func openAppSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}


// MARK: - 后端客户端（把 URL 改成你的接口）
struct BackendClient {
    static let shared = BackendClient()

    func postSessionStart(timestamp: Date, latitude: Double?, longitude: Double?) async throws {
        guard let url = URL(string: "https://api.example.com/sessions/start") else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")

        var body: [String: Any] = [
            "timestamp": ISO8601DateFormatter().string(from: timestamp)
        ]
        if let lat = latitude, let lon = longitude {
            body["lat"] = lat
            body["lon"] = lon
        } else {
            body["isPrecise"] = false
        }

        req.httpBody = try JSONSerialization.data(withJSONObject: body, options: [])
        _ = try await URLSession.shared.data(for: req)
    }
}


fileprivate let moodOptions   = ["Calm", "Sad", "Anxious", "Angry", "Relieved"]
fileprivate let reasonOptions = ["Work", "Study", "Relationship", "Health", "Other"]
fileprivate let placeOptions  = ["Home", "School", "Workplace", "Outdoor", "Transit"]

// MARK: - 工具
extension TimeInterval {
    var hmsTuple: (h:Int, m:Int, s:Int) {
        let total = Int(self.rounded())
        return (total/3600, (total%3600)/60, total%60)
    }
    var mmssString: String {
        let t = hmsTuple
        return t.h > 0 ? String(format: "%d:%02d:%02d", t.h, t.m, t.s)
                       : String(format: "%02d:%02d", t.m, t.s)
    }
}
fileprivate let startFormatter: DateFormatter = {
    let f = DateFormatter()
    f.dateFormat = "yyyy/MM/dd HH:mm"
    return f
}()



// MARK: - 记录界面
struct RecordScreen: View {

    // 用 State 保存正在编辑的 entry
    @State private var entry: RecordEntry
    @EnvironmentObject private var loc: LocationManager
    @State private var needCoord = true
    private let locTicker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    @State private var showNoLocationAlert = false
    
    let onSave: (RecordEntry) -> Void
    let onDiscard: () -> Void

    // 时长编辑
    @State private var showDurationPicker = false
    @State private var durHour = 0
    @State private var durMin  = 3
    @State private var durSec  = 0

    
    private struct DurationWheelPopover: View {
        @Binding var hour: Int
        @Binding var min: Int
        @Binding var sec: Int
        var onChange: (Int, Int, Int) -> Void
        var onDone: () -> Void

        var body: some View {
            VStack(spacing: 0) {
                // 标题栏
                HStack {
                    Text("Edit Duration")
                        .font(.headline)
                    Spacer()
                    Button("Done") { onDone() }
                        .font(.headline)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)

                Divider()

                // 三个滚轮（时/分/秒）
                HStack(spacing: 0) {
                    Picker("Hour", selection: $hour) {
                        ForEach(0..<12, id: \.self) { Text("\($0) h") }
                    }
                    .labelsHidden()
                    .frame(maxWidth: .infinity)
                    .pickerStyle(.wheel)
                    .clipped()

                    Picker("Min", selection: $min) {
                        ForEach(0..<60, id: \.self) { Text("\($0) m") }
                    }
                    .labelsHidden()
                    .frame(maxWidth: .infinity)
                    .pickerStyle(.wheel)
                    .clipped()

                    Picker("Sec", selection: $sec) {
                        ForEach(0..<60, id: \.self) { Text("\($0) s") }
                    }
                    .labelsHidden()
                    .frame(maxWidth: .infinity)
                    .pickerStyle(.wheel)
                    .clipped()
                }
                .frame(height: 210)
                .onChange(of: hour) { onChange(hour, min, sec) }
                .onChange(of: min)  { onChange(hour, min, sec) }
                .onChange(of: sec)  { onChange(hour, min, sec) }
            }
            .presentationDetents([.height(280), .medium]) // iPhone 上 sheet 的高度
        }
    }


    // 选项（≥5）
    private let moodOptions   = ["🙂","😢","😠","😰","😌","😭","😴"]
    private let reasonOptions = ["🏫","💼","💬","❤️","💊","💰","🕹️"]
    private let placeOptions  = ["🏠","🏫","🏢","🚇","🌳","🏥","🏬"]


    // 日期显示
    private let startFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy/MM/dd HH:mm"
        return f
    }()

    // 自定义 init：把入参塞进 State
    init(entry: RecordEntry, onSave: @escaping (RecordEntry) -> Void,
         onDiscard: @escaping () -> Void = {}
    ) {
        self._entry = State(initialValue: entry)
        self.onSave = onSave
        self.onDiscard = onDiscard
        let t = entry.duration.hmsTuple
        self._durHour = State(initialValue: t.h)
        self._durMin  = State(initialValue: t.m)
        self._durSec  = State(initialValue: t.s)
    }

    var body: some View {
        VStack(spacing: 0) {
            // 顶部：开始时间 & Take
            HStack {
                Text(startFormatter.string(from: entry.start))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Spacer()

                // 点一下就进入编辑
                Button {
                    // 可选触感反馈
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    showDurationPicker = true
                } label: {
                    Text("Take: \(entry.duration.mmssString)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.thinMaterial, in: Capsule())
                }
                .popover(isPresented: $showDurationPicker, attachmentAnchor: .rect(.bounds), arrowEdge: .top) {
                    DurationWheelPopover(
                        hour: $durHour, min: $durMin, sec: $durSec,
                        onChange: { h, m, s in
                            // 实时更新右上角显示
                            entry.duration = TimeInterval(h*3600 + m*60 + s)
                        },
                        onDone: { showDurationPicker = false }
                    )
                    .frame(width: 300, height: 280) // iPhone 会退化成 sheet
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 8)

            Divider()

            // 内容区域
            VStack(spacing: 18) {
                // 分组：Mood / Reason / Place 行

                LabeledEmojiRow(title: "Mood",
                                options: moodOptions,
                                selection: Binding(
                                    get: { entry.mood },
                                    set: { entry.mood = $0 }
                                ))

                LabeledEmojiRow(title: "Reason",
                                options: reasonOptions,
                                selection: Binding(
                                    get: { entry.reason },
                                    set: { entry.reason = $0 }
                                ))

                LabeledEmojiRow(title: "Place",
                                options: placeOptions,
                                selection: Binding(
                                    get: { entry.place },
                                    set: { entry.place = $0 }
                                ))


                // Comments
                VStack(alignment: .leading, spacing: 8) {
                    Text("Comments")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    ZStack(alignment: .topLeading) {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.gray.opacity(0.14))
                            .frame(minHeight: 140)

                        TextEditor(text: $entry.comments)
                            .padding(8)
                            .frame(minHeight: 140)
                            .scrollContentBackground(.hidden)
                            .background(Color.clear)
                    }
                }
            }
            .onAppear {
                // 进入记录页时先尝试写入坐标（如果还没有）
                if entry.latitude == nil, let c = loc.lastKnownLocation?.coordinate {
                    entry.latitude = c.latitude
                    entry.longitude = c.longitude
                    print("RecordScreen onAppear set coord:", c.latitude, c.longitude)
                }
            }
            .task {
                            if entry.latitude == nil, let c = loc.lastKnownLocation?.coordinate {
                                entry.latitude = c.latitude
                                entry.longitude = c.longitude
                                needCoord = false
                                print("RecordScreen .task set coord:", c.latitude, c.longitude)
                            }
                        }
            .padding(.horizontal, 16)
            .padding(.top, 14)

            Spacer(minLength: 12)

            // 底部按钮
            HStack(spacing: 16) {
                Button("Discard") { onDiscard() }
                    .buttonStyle(PillStyle(foreground: .primary.opacity(0.45),
                                           background: .gray.opacity(0.25)))

                Button("Save") {
                                    if entry.latitude == nil || entry.longitude == nil {
                                        if let c = loc.lastKnownLocation?.coordinate {
                                            entry.latitude = c.latitude
                                            entry.longitude = c.longitude
                                            print("RecordScreen Save fill coord:", c.latitude, c.longitude)
                                        } else {
                                            showNoLocationAlert = true
                                            return
                                        }
                                    }
                                    // 避免 “presenting while in progress”
                                    DispatchQueue.main.async { onSave(entry) }
                                }
                                .buttonStyle(PillStyle(foreground: .white,
                                                       background: Color.blue.opacity(0.9)))
                            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
        .navigationTitle("")  // 贴近线框
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showDurationPicker) {
            DurationSheet(durHour: $durHour, durMin: $durMin, durSec: $durSec) {
                setDuration(h: durHour, m: durMin, s: durSec)
                showDurationPicker = false
            }
        }
        .onAppear {
            // 默认选中第一个，避免空值
            if entry.mood.isEmpty   { entry.mood   = moodOptions.first! }
            if entry.reason.isEmpty { entry.reason = reasonOptions.first! }
            if entry.place.isEmpty  { entry.place  = placeOptions.first! }
        }
        
        .onReceive(locTicker) { _ in
                    guard needCoord, entry.latitude == nil else { return }
                    if let c = loc.lastKnownLocation?.coordinate {
                        entry.latitude = c.latitude
                        entry.longitude = c.longitude
                        needCoord = false
                        print("RecordScreen auto set coord:", c.latitude, c.longitude)
                    }
                }
        .alert("正在获取当前位置…", isPresented: $showNoLocationAlert) {
                    Button("继续保存（不带地点）", role: .destructive) {
                        DispatchQueue.main.async { onSave(entry) }
                    }
                    Button("稍后再试", role: .cancel) { }
                } message: {
                    Text("我们还没拿到坐标。你可以稍等几秒，或继续保存。")
                }

    }

    private func setDuration(h: Int, m: Int, s: Int) {
        entry.duration = TimeInterval(h*3600 + m*60 + s)
    }
}

// MARK: - 一条“Emoji 选项行”（无 leading 图标）
private struct LabeledEmojiRow: View {
    let title: String
    let options: [String]
    @Binding var selection: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            // 灰色背景 + emoji 选项 + 分隔竖线
            HStack(spacing: 0) {
                ForEach(options.indices, id: \.self) { idx in
                    let emoji = options[idx]
                    Button {
                        selection = emoji
                    } label: {
                        Text(emoji)
                            .font(.system(size: 22))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(selection == emoji
                                        ? Color.blue.opacity(0.15)
                                        : Color.clear)
                    }
                    .buttonStyle(.plain)

                    if idx < options.count - 1 {
                        Rectangle()
                            .fill(Color.gray.opacity(0.35))
                            .frame(width: 1, height: 24)
                    }
                }
            }
            .padding(.horizontal, 8)
            .background(Color.gray.opacity(0.14))
            .cornerRadius(6)
        }
    }
}

// MARK: - Duration 弹窗（沿用你之前的）
private struct DurationSheet: View {
    @Binding var durHour: Int
    @Binding var durMin: Int
    @Binding var durSec: Int
    var onDone: () -> Void

    var body: some View {
        NavigationStack {
            VStack {
                HStack {
                    Picker("Hour", selection: $durHour) { ForEach(0..<12, id: \.self) { Text("\($0) h") } }
                        .pickerStyle(.wheel)
                    Picker("Min", selection: $durMin) { ForEach(0..<60, id: \.self) { Text("\($0) m") } }
                        .pickerStyle(.wheel)
                    Picker("Sec", selection: $durSec) { ForEach(0..<60, id: \.self) { Text("\($0) s") } }
                        .pickerStyle(.wheel)
                }
                .frame(height: 220)
                Spacer()
            }
            .navigationTitle("Edit Duration")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel", action: onDone) }
                ToolbarItem(placement: .confirmationAction) { Button("Done", action: onDone) }
            }
        }
    }
}

// MARK: - 胶囊按钮样式
private struct PillStyle: ButtonStyle {
    let foreground: Color
    let background: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 20, weight: .heavy, design: .rounded))
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(background.opacity(configuration.isPressed ? 0.8 : 1.0),
                        in: Capsule())
            .foregroundStyle(foreground)
    }
}
