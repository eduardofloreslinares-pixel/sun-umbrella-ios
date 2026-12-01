import SwiftUI

struct ContentView: View {
    @StateObject private var location = LocationManager()
    @State private var now = Date()
    // Minutes from now along the preview slider (0 = now).
    @State private var previewOffsetMinutes: Double = 0
    @State private var isPreviewing = false

    private let timer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    var body: some View {
        let displayDate = isPreviewing ? now.addingTimeInterval(previewOffsetMinutes * 60) : now
        let sun = SolarCalculator.position(
            latitude: location.latitude, longitude: location.longitude, date: displayDate)
        let isNight = sun.elevation < 0
        let sunset = sun.sunset ?? now.addingTimeInterval(3600)
        let minutesToSunset = max(0, sunset.timeIntervalSince(now) / 60)

        ZStack {
            SunSceneView(sun: sun, heading: location.heading,
                         isNight: isNight, dimmed: isNight)

            VStack {
                // Top info: time, sun data and heading. Minimal, visual first.
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(displayDate, style: .time)
                            .font(.title2).bold()
                        Text(isPreviewing ? "Preview" : "Now")
                            .font(.caption)
                            .padding(.horizontal, 8).padding(.vertical, 2)
                            .background(Color.black.opacity(0.35))
                            .clipShape(Capsule())
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Sun \(Int(sun.elevation))° · \(compassPoint(sun.azimuth))")
                            .font(.caption).bold()
                        Text("Facing \(compassPoint(location.heading)) \(Int(location.heading))°")
                            .font(.caption)
                        Text("Sunset \(sunset, style: .time)")
                            .font(.caption)
                    }
                }
                .foregroundColor(.white)
                .shadow(color: .black.opacity(0.6), radius: 4)
                .padding()

                Spacer()

                if !location.hasLocation {
                    Text("Using Lima as a starting point — allow location for your exact sun.")
                        .font(.caption)
                        .foregroundColor(.white)
                        .padding(8)
                        .background(Color.black.opacity(0.4))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }

                // Bottom controls: time slider + Now button.
                VStack(spacing: 8) {
                    if isNight {
                        Text("Night — the slider wakes up at sunrise")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.8))
                    } else {
                        HStack {
                            Image(systemName: "sun.max.fill").foregroundColor(.yellow)
                            Slider(value: $previewOffsetMinutes,
                                   in: 0...max(minutesToSunset, 1),
                                   step: 1,
                                   onEditingChanged: { editing in
                                       isPreviewing = editing || previewOffsetMinutes > 0
                                   })
                            Image(systemName: "sunset.fill").foregroundColor(.orange)
                        }
                        .padding(.horizontal)
                    }

                    Button(action: {
                        previewOffsetMinutes = 0
                        isPreviewing = false
                        now = Date()
                    }) {
                        Text("Now")
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding(.horizontal, 28)
                            .padding(.vertical, 10)
                            .background(Color.black.opacity(0.45))
                            .clipShape(Capsule())
                    }
                    .disabled(!isPreviewing)
                    .opacity(isPreviewing ? 1 : 0.6)
                }
                .padding(.bottom, 28)
            }
        }
        .onAppear { location.requestAccess() }
        .onReceive(timer) { newNow in
            if !isPreviewing { now = newNow }
        }
        .onChange(of: previewOffsetMinutes) { _, value in
            isPreviewing = value > 0
        }
    }

    private func compassPoint(_ degrees: Double) -> String {
        let points = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        let index = Int((degrees + 22.5) / 45) % 8
        return points[index]
    }
}

#Preview {
    ContentView()
}
