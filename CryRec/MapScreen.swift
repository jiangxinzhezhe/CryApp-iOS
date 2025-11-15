import SwiftUI
import MapKit
import CoreLocation

struct MapScreen: View {
    @EnvironmentObject private var store: RecordStore
    @EnvironmentObject private var loc: LocationManager

    // New MapKit camera (iOS 17+)
    @State private var camera: MapCameraPosition = .automatic

    // MARK: - Body
    var body: some View {
        ZStack(alignment: .top) {
            // Map
            Map(position: $camera) {
                // show user's dot
                UserAnnotation()

                // all saved pins
                ForEach(pins) { pin in
                    Annotation(pin.title, coordinate: pin.coord) {
                        markerView(for: pin)
                    }
                }
            }
            .mapStyle(.standard(elevation: .realistic))
            .ignoresSafeArea(edges: .top)

            // Top overlay (title & quick filters like the mock)
            VStack(spacing: 12) {
                Text("我和朋友")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(radius: 8)

                HStack(spacing: 12) {
                    topPill(system: "globe")
                    topPill(system: "person.2.fill")
                    topPill(system: "person.crop.circle")
                }
            }
            .padding(.top, 16)
        }
        .safeAreaInset(edge: .bottom) {
            // Reuse your existing bottom bar component
            BottomNavBar(active: .map)      // StartScreen 用 .home
                .padding(.bottom, 8)
        }
        .onAppear {
            // Focus to newest entry, else to current location
            if let c = latestCoord(in: store.entries) {
                camera = region(center: c)
            } else if let c = loc.lastKnownLocation?.coordinate {
                camera = region(center: c)
            }
        }
        // iOS 17 onChange form with (old,new) is more type-inference friendly
        .onChange(of: store.entries) { _, newValue in
            if let c = latestCoord(in: newValue) {
                withAnimation(.easeInOut) { camera = region(center: c) }
            }
        }
    }

    // MARK: - Pins
    private struct PinItem: Identifiable {
        let id: UUID
        let coord: CLLocationCoordinate2D
        let emoji: String
        let title: String
    }

    private var pins: [PinItem] {
        var result: [PinItem] = []
        for e in store.entries {
            guard let lat = e.latitude, let lon = e.longitude else { continue }
            let coord = CLLocationCoordinate2D(latitude: lat, longitude: lon)
            let title: String = e.mood.isEmpty ? "🙂" : e.mood
            let item = PinItem(id: e.id, coord: coord, emoji: emoji(for: e.place), title: title)
            result.append(item)
        }
        return result
    }

    // MARK: - Helpers
    private func emoji(for place: String) -> String {
        switch place {
        case "Home": return "🏠"
        case "Workplace": return "🏢"
        case "Transit": return "🚇"
        case "Outdoor": return "🌳"
        default: return "📍"
        }
    }

    private func latestCoord(in entries: [RecordEntry]) -> CLLocationCoordinate2D? {
        // Newest by start time
        guard let last = entries.sorted(by: { $0.start > $1.start }).first,
              let lat = last.latitude, let lon = last.longitude
        else { return nil }
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    private func region(center: CLLocationCoordinate2D,
                        span: MKCoordinateSpan = .init(latitudeDelta: 0.2, longitudeDelta: 0.2))
    -> MapCameraPosition {
        let reg = MKCoordinateRegion(center: center, span: span)
        return .region(reg)
    }

    @ViewBuilder
    private func markerView(for pin: PinItem) -> some View {
        ZStack {
            Circle().fill(.ultraThinMaterial).frame(width: 38, height: 38)
            Text(pin.emoji).font(.title3)
        }
        .overlay(Circle().stroke(.white, lineWidth: 2))
        .shadow(radius: 6, y: 2)
    }

    @ViewBuilder
    private func topPill(system name: String) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14)
                .fill(.ultraThinMaterial)
                .frame(width: 56, height: 40)
            Image(systemName: name)
                .foregroundStyle(.white)
                .font(.system(size: 18, weight: .semibold))
                .shadow(radius: 6)
        }
    }
}
