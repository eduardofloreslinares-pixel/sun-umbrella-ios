# Sun Umbrella ☀️🌂

A tiny, visual sun-position app: a little man with a colourful umbrella stands
in the centre of the screen. Turn your phone and the scene rotates with your
compass heading — the sun appears when you face it. Sun rays and the shadows
of the man and the umbrella show where the light comes from, even when the sun
is off-screen.

- **Sun math on-device:** the NOAA / Meeus solar-position algorithm
  (declination, hour angle, azimuth, elevation) runs from your location, date
  and time. No internet, no paid service, no weather.
- **Compass:** turning the phone left/right rotates the view (CoreLocation
  heading). The sun appears when you face it.
- **Shadows:** high sun = short shadows, low sun = long shadows, sunset =
  warm orange light. At night the scene is dark and the man is dimly visible.
- **Time slider:** preview the sun's movement from now until sunset, with a
  **Now** button to jump back to the current position. At night the slider is
  disabled until sunrise.

## How it works

1. Allow location when asked (used only on-device to compute the sun).
2. Hold the phone up and turn around: the sun, rays and shadows move with you.
3. Drag the slider at the bottom to preview the rest of the day; tap **Now**
   to return to the live position.

## Install on iPhone with SideStore (unsigned IPA)

1. Open the **Actions** tab of this repository and download the
   `SunUmbrella-unsigned` artifact from the latest successful
   "Build unsigned IPA" run. It contains `SunUmbrella-unsigned.ipa`.
2. Send the `.ipa` to your iPhone (AirDrop, Files, etc.).
3. In SideStore, install the `.ipa` (SideStore signs it with your own
   Apple ID, as with any sideloaded app).
4. Open **Sun Umbrella**, allow location, and turn around to find the sun.

## Build it yourself

Open `SunUmbrella.xcodeproj` in Xcode 16+ on a Mac, pick your iPhone as the
destination, and press Run. iOS 17.0+.

## Files

- `SunUmbrella/App.swift` — app entry point
- `SunUmbrella/ContentView.swift` — scene + slider + Now button
- `SunUmbrella/SunSceneView.swift` — sky, sun, rays, shadows, man & umbrella
- `SunUmbrella/SolarCalculator.swift` — NOAA solar position algorithm
- `SunUmbrella/LocationManager.swift` — CoreLocation latitude/longitude/heading
- `.github/workflows/build-ipa.yml` — macOS GitHub Actions unsigned IPA build
