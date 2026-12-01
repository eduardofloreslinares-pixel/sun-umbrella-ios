import Foundation

/// Solar position, calculated fully on-device from latitude, longitude,
/// date and time. No network, no paid service.
/// Implementation of the NOAA solar calculator algorithm
/// (based on Meeus, "Astronomical Algorithms").
struct SolarPosition {
    /// Degrees clockwise from true north (0 = north, 90 = east, 180 = south, 270 = west).
    let azimuth: Double
    /// Degrees above the horizon. Negative when the sun is below the horizon.
    let elevation: Double
    /// Zenith angle in degrees (90 - elevation).
    let zenith: Double
    let sunrise: Date?
    let sunset: Date?
    let solarNoon: Date?
}

enum SolarCalculator {

    static func position(latitude: Double, longitude: Double, date: Date) -> SolarPosition {
        let tz = TimeZone.current
        let cal = Calendar.current
        let julianDay = julianDay(from: date)
        let t = (julianDay - 2451545.0) / 36525.0

        let geomMeanLongSun = (280.46646 + t * (36000.76983 + t * 0.0003032)).truncatingRemainder(dividingBy: 360)
        let geomMeanAnomSun = 357.52911 + t * (35999.05029 - 0.0001537 * t)
        let eccentEarthOrbit = 0.016708634 - t * (0.000042037 + 0.0000001267 * t)
        let sunEqOfCtr = sinDeg(geomMeanAnomSun) * (1.914602 - t * (0.004817 + 0.000014 * t))
            + sinDeg(2 * geomMeanAnomSun) * (0.019993 - 0.000101 * t)
            + sinDeg(3 * geomMeanAnomSun) * 0.000289
        let sunTrueLong = geomMeanLongSun + sunEqOfCtr
        let sunAppLong = sunTrueLong - 0.00569 - 0.00478 * sinDeg(125.04 - 1934.136 * t)
        let meanObliqEcliptic = 23 + (26 + ((21.448 - t * (46.815 + t * (0.00059 - t * 0.001813)))) / 60) / 60
        let obliqCorr = meanObliqEcliptic + 0.00256 * cosDeg(125.04 - 1934.136 * t)
        let sunDeclination = asinDeg(sinDeg(obliqCorr) * sinDeg(sunAppLong))

        let varY = tanDeg(obliqCorr / 2) * tanDeg(obliqCorr / 2)
        let eqOfTime = 4 * rad2deg(
            varY * sinDeg(2 * geomMeanLongSun)
            - 2 * eccentEarthOrbit * sinDeg(geomMeanAnomSun)
            + 4 * eccentEarthOrbit * varY * sinDeg(geomMeanAnomSun) * cosDeg(2 * geomMeanLongSun)
            - 0.5 * varY * varY * sinDeg(4 * geomMeanLongSun)
            - 1.25 * eccentEarthOrbit * eccentEarthOrbit * sinDeg(2 * geomMeanAnomSun)
        )

        // True solar time in minutes.
        let components = cal.dateComponents(in: tz, from: date)
        let minutesOfDay = Double((components.hour ?? 0) * 60 + (components.minute ?? 0))
            + Double(components.second ?? 0) / 60.0
        // tzOffsetMinutes is already in minutes (secondsFromGMT / 60),
        // so it must NOT be multiplied by 60 again here.
        let tzOffsetMinutes = Double(tz.secondsFromGMT(for: date)) / 60.0
        var trueSolarTime = (minutesOfDay + eqOfTime + 4 * longitude - tzOffsetMinutes)
            .truncatingRemainder(dividingBy: 1440)
        if trueSolarTime < 0 { trueSolarTime += 1440 }

        var hourAngle = trueSolarTime / 4 - 180
        if hourAngle < -180 { hourAngle += 360 }

        let latRad = deg2rad(latitude)
        let decRad = deg2rad(sunDeclination)
        let haRad = deg2rad(hourAngle)

        let cosZenith = sin(latRad) * sin(decRad) + cos(latRad) * cos(decRad) * cos(haRad)
        let zenith = rad2deg(acos(max(-1, min(1, cosZenith))))
        let elevation = 90 - zenith

        // Azimuth, clockwise from north.
        var azimuth = rad2deg(atan2(
            sin(haRad),
            cos(haRad) * sin(latRad) - tan(decRad) * cos(latRad)
        )) + 180
        azimuth = azimuth.truncatingRemainder(dividingBy: 360)
        if azimuth < 0 { azimuth += 360 }

        let (sunrise, sunset, solarNoon) = riseSet(
            latitude: latitude, longitude: longitude, date: date,
            declination: sunDeclination, eqOfTime: eqOfTime, timeZone: tz
        )

        return SolarPosition(
            azimuth: azimuth, elevation: elevation, zenith: zenith,
            sunrise: sunrise, sunset: sunset, solarNoon: solarNoon
        )
    }

    // MARK: - Sunrise / sunset

    private static func riseSet(
        latitude: Double, longitude: Double, date: Date,
        declination: Double, eqOfTime: Double, timeZone: TimeZone
    ) -> (Date?, Date?, Date?) {
        let cal = Calendar.current
        let startOfDay = cal.startOfDay(for: date)
        let tzOffsetMinutes = Double(timeZone.secondsFromGMT(for: date)) / 60.0

        let latRad = deg2rad(latitude)
        let decRad = deg2rad(declination)
        // Zenith for sunrise/sunset, including refraction: 90.833 degrees.
        let cosH = (cosDeg(90.833) - sin(latRad) * sin(decRad)) / (cos(latRad) * cos(decRad))
        guard cosH >= -1, cosH <= 1 else { return (nil, nil, nil) } // polar day/night

        let hourAngle = rad2deg(acos(cosH))
        let solarNoonMinutes = 720 - 4 * longitude - eqOfTime + tzOffsetMinutes
        let sunriseMinutes = solarNoonMinutes - hourAngle * 4
        let sunsetMinutes = solarNoonMinutes + hourAngle * 4

        func dateAt(minutes: Double) -> Date? {
            startOfDay.addingTimeInterval(minutes * 60)
        }
        return (dateAt(minutes: sunriseMinutes), dateAt(minutes: sunsetMinutes),
                dateAt(minutes: solarNoonMinutes))
    }

    // MARK: - Helpers

    private static func julianDay(from date: Date) -> Double {
        date.timeIntervalSince1970 / 86400.0 + 2440587.5
    }

    private static func deg2rad(_ d: Double) -> Double { d * .pi / 180 }
    private static func rad2deg(_ r: Double) -> Double { r * 180 / .pi }
    private static func sinDeg(_ d: Double) -> Double { sin(deg2rad(d)) }
    private static func cosDeg(_ d: Double) -> Double { cos(deg2rad(d)) }
    private static func tanDeg(_ d: Double) -> Double { tan(deg2rad(d)) }
    private static func asinDeg(_ x: Double) -> Double { rad2deg(asin(x)) }
}
