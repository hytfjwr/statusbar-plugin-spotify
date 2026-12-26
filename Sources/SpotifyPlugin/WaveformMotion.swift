import Foundation

/// Bar heights of the waveform over time.
enum WaveformMotion {
    static let barCount = 5
    static let minHeight: CGFloat = 3
    static let maxHeight: CGFloat = 14

    static func height(ofBar index: Int, at date: Date) -> CGFloat {
        let t = date.timeIntervalSinceReferenceDate

        // Each bar walks between random target heights at its own tempo,
        // smoothed for organic motion.
        let rate = 5.5 + Double(index) * 0.9
        let tickFloat = t * rate
        let tick = floor(tickFloat)
        let frac = tickFloat - tick
        let v0 = hash(Double(index) * 31.7 + tick)
        let v1 = hash(Double(index) * 31.7 + tick + 1)
        let smoothed = frac * frac * (3 - 2 * frac)
        let primary = v0 * (1 - smoothed) + v1 * smoothed

        // Slow global "breath" — overall amplitude swells in and out.
        let breath = 0.5 + 0.5 * sin(t * 0.7 + Double(index) * 0.2)

        // Off-beat global pulse with slight period jitter per bar so it never
        // looks perfectly synchronized.
        let beatPeriod = 1.18 + hash(Double(index) * 5.3) * 0.25
        let beatPhase = (t / beatPeriod).truncatingRemainder(dividingBy: 1)
        let beat = pow(max(0, 1 - beatPhase * 4.0), 2.2) * 0.45

        // Bass weighting — leftmost bars feel the beat more.
        let bassWeight = 1.0 - Double(index) / Double(max(barCount - 1, 1)) * 0.65

        // Occasional fast jitter — high-frequency wobble for liveliness.
        let jitter = sin(t * (17.0 + Double(index) * 2.1) + Double(index)) * 0.08

        let raw = primary * (0.55 + breath * 0.4) + beat * bassWeight + jitter
        let value = max(0.08, min(1, raw))
        return minHeight + CGFloat(value) * (maxHeight - minHeight)
    }

    private static func hash(_ seed: Double) -> Double {
        var x = sin(seed * 12.9898 + 78.233) * 43758.5453
        x -= floor(x)
        return x
    }
}
