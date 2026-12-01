import SwiftUI

/// Full-screen scene: a little man with a colourful umbrella in the centre.
/// Turning the phone (compass heading) rotates the view; the sun, its rays
/// and the shadows show where the light comes from, even off-screen.
struct SunSceneView: View {
    let sun: SolarPosition
    let heading: Double        // degrees clockwise from true north
    let isNight: Bool
    let dimmed: Bool           // night: man dimly visible

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let horizonY = size.height * 0.68
            let centre = CGPoint(x: size.width / 2, y: horizonY)
            let relative = normalizedAngle(sun.azimuth - heading) // -180...180
            let sunVisible = sun.elevation > -1 && abs(relative) < 75
            let manHeight = min(size.width, size.height) * 0.30

            ZStack {
                skyGradient(elevation: sun.elevation)
                if isNight { stars(in: size) }
                sunGlow(size: size, centre: centre, horizonY: horizonY,
                        relative: relative, sunVisible: sunVisible)

                // Ground plane.
                ground(size: size, horizonY: horizonY, elevation: sun.elevation)

                // Shadows (only while the sun is up).
                if sun.elevation > 0 {
                    shadows(centre: centre, manHeight: manHeight,
                            relative: relative, elevation: sun.elevation)
                }

                // The man with his umbrella, always in the centre.
                manWithUmbrella(at: centre, height: manHeight, dimmed: dimmed)

                // Off-screen sun indicator: an arrow at the edge pointing
                // towards the sun, so its direction is always readable.
                if sun.elevation > 0 && !sunVisible {
                    offScreenIndicator(size: size, relative: relative)
                }
            }
        }
        .ignoresSafeArea()
    }

    // MARK: - Sky

    private func skyGradient(elevation: Double) -> some View {
        let colors: [Color]
        if elevation < -6 {
            colors = [Color(red: 0.04, green: 0.06, blue: 0.16),
                      Color(red: 0.10, green: 0.14, blue: 0.28)]
        } else if elevation < 0 {
            colors = [Color(red: 0.25, green: 0.18, blue: 0.38),
                      Color(red: 0.95, green: 0.55, blue: 0.35)]
        } else if elevation < 12 {
            // Sunset / sunrise: warm light.
            colors = [Color(red: 0.55, green: 0.45, blue: 0.75),
                      Color(red: 1.0, green: 0.62, blue: 0.30)]
        } else if elevation < 45 {
            colors = [Color(red: 0.30, green: 0.58, blue: 0.88),
                      Color(red: 0.75, green: 0.89, blue: 0.96)]
        } else {
            colors = [Color(red: 0.20, green: 0.52, blue: 0.88),
                      Color(red: 0.65, green: 0.85, blue: 0.98)]
        }
        return LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
    }

    private func stars(in size: CGSize) -> some View {
        ZStack {
            ForEach(0..<40, id: \.self) { i in
                let x = Double((i * 137) % 100) / 100 * size.width
                let y = Double((i * 89) % 55) / 100 * size.height
                Circle()
                    .fill(Color.white.opacity(0.5 + Double(i % 3) * 0.15))
                    .frame(width: 2 + Double(i % 3), height: 2 + Double(i % 3))
                    .position(x: x, y: y)
            }
        }
    }

    // MARK: - Ground

    private func ground(size: CGSize, horizonY: CGFloat, elevation: Double) -> some View {
        let color: Color
        if elevation < -6 {
            color = Color(red: 0.08, green: 0.12, blue: 0.10)
        } else if elevation < 12 {
            color = Color(red: 0.55, green: 0.48, blue: 0.28)
        } else {
            color = Color(red: 0.45, green: 0.68, blue: 0.35)
        }
        return Rectangle()
            .fill(color)
            .frame(width: size.width, height: size.height - horizonY)
            .position(x: size.width / 2, y: horizonY + (size.height - horizonY) / 2)
    }

    // MARK: - Sun

    private func sunGlow(size: CGSize, centre: CGPoint, horizonY: CGFloat,
                         relative: Double, sunVisible: Bool) -> some View {
        Group {
            if sunVisible {
                let x = centre.x + CGFloat(relative / 75) * (size.width / 2 - 40)
                let y = horizonY - CGFloat(max(sun.elevation, 0) / 90) * horizonY * 0.85
                let warm = sun.elevation < 15
                ZStack {
                    // Rays.
                    ForEach(0..<12, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 3)
                            .fill((warm ? Color.orange : Color.yellow).opacity(0.85))
                            .frame(width: 5, height: 34)
                            .offset(y: -52)
                            .rotationEffect(.degrees(Double(i) * 30))
                    }
                    Circle()
                        .fill(warm ? Color.orange : Color.yellow)
                        .frame(width: 64, height: 64)
                        .shadow(color: (warm ? Color.orange : Color.yellow).opacity(0.7),
                                radius: 30)
                }
                .position(x: x, y: y)
            }
        }
    }

    private func offScreenIndicator(size: CGSize, relative: Double) -> some View {
        let pointingRight = relative > 0
        return HStack {
            if !pointingRight {
                Image(systemName: "arrow.left")
                    .font(.title2).foregroundColor(.yellow)
                    .padding(.leading, 24)
                Spacer()
            } else {
                Spacer()
                Image(systemName: "arrow.right")
                    .font(.title2).foregroundColor(.yellow)
                    .padding(.trailing, 24)
            }
        }
        .position(x: size.width / 2, y: size.height * 0.30)
    }

    // MARK: - Shadows

    private func shadows(centre: CGPoint, manHeight: CGFloat,
                         relative: Double, elevation: Double) -> some View {
        // Long shadows when the sun is low, short shadows when it is high.
        let tanElev = tan(elevation * .pi / 180)
        let factor = tanElev > 0.05 ? min(2.6, 1 / tanElev) : 2.6
        let length = manHeight * CGFloat(factor) * 0.55
        let rad = relative * .pi / 180
        // Shadow falls away from the sun.
        let dx = -sin(rad) * length
        let dy = -cos(rad) * length * 0.45
        let angle = atan2(dy, dx)

        return ZStack {
            // Man's shadow.
            Ellipse()
                .fill(Color.black.opacity(0.30))
                .frame(width: manHeight * 0.95, height: manHeight * 0.22)
                .rotationEffect(.radians(angle))
                .position(x: centre.x + dx * 0.5, y: centre.y + 6 + dy * 0.5)
            // Umbrella's shadow, offset further out.
            Ellipse()
                .fill(Color.black.opacity(0.22))
                .frame(width: manHeight * 1.15, height: manHeight * 0.26)
                .rotationEffect(.radians(angle))
                .position(x: centre.x + dx, y: centre.y + 10 + dy)
        }
    }

    // MARK: - Man with umbrella

    private func manWithUmbrella(at centre: CGPoint, height: CGFloat, dimmed: Bool) -> some View {
        let opacity = dimmed ? 0.55 : 1.0
        let w = height * 0.62
        return ZStack {
            // Umbrella pole.
            RoundedRectangle(cornerRadius: 2)
                .fill(Color.brown)
                .frame(width: 4, height: height * 0.62)
                .offset(x: height * 0.10, y: -height * 0.18)
            // Colourful canopy: alternating red / yellow wedges.
            UmbrellaCanopy()
                .frame(width: w * 1.9, height: w * 0.95)
                .offset(x: height * 0.10, y: -height * 0.52)
            // Head.
            Circle()
                .fill(Color(red: 0.96, green: 0.80, blue: 0.65))
                .frame(width: height * 0.20, height: height * 0.20)
                .offset(y: -height * 0.22)
            // Body.
            Capsule()
                .fill(Color(red: 0.20, green: 0.45, blue: 0.75))
                .frame(width: height * 0.24, height: height * 0.34)
                .offset(y: height * 0.02)
            // Legs.
            HStack(spacing: height * 0.06) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color(red: 0.25, green: 0.25, blue: 0.35))
                    .frame(width: height * 0.09, height: height * 0.26)
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color(red: 0.25, green: 0.25, blue: 0.35))
                    .frame(width: height * 0.09, height: height * 0.26)
            }
            .offset(y: height * 0.30)
        }
        .opacity(opacity)
        .position(centre)
    }

    private func normalizedAngle(_ degrees: Double) -> Double {
        var a = degrees.truncatingRemainder(dividingBy: 360)
        if a > 180 { a -= 360 }
        if a < -180 { a += 360 }
        return a
    }
}

/// A semicircular umbrella canopy: red with yellow stripes.
struct UmbrellaCanopy: View {
    var body: some View {
        SemicircleShape()
            .fill(Color.red)
            .overlay(
                HStack(spacing: 0) {
                    Color.clear
                    Color.yellow
                    Color.clear
                    Color.yellow
                    Color.clear
                }
                .clipShape(SemicircleShape())
            )
    }
}

struct SemicircleShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addArc(center: CGPoint(x: rect.midX, y: rect.maxY), radius: rect.width / 2,
                 startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
        p.closeSubpath()
        return p
    }
}
