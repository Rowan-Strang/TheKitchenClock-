import ActivityKit
import Foundation
import OSLog

nonisolated struct AirplaneLiveActivityAttributes: ActivityAttributes {
    static let logger = Logger(subsystem: "com.rowan.TheKitchenClock", category: "AirplaneTest")

    nonisolated struct ContentState: Codable, Hashable {
        enum ClockStyle: String, Codable {
            case wallpaper
            case splitFlap
            case minuteBurst
            case flapBurst
            case allFlaps
            case mechanicalFlaps
        }

        enum Comparison: String, Codable, CaseIterable {
            case control
            case colourBands
            case waveDistortion
            case layerEcho
            case maskedChecks

            var title: String {
                switch self {
                case .control: "Plain control"
                case .colourBands: "Colour bands"
                case .waveDistortion: "Wave distortion"
                case .layerEcho: "Layer echo"
                case .maskedChecks: "Masked checks"
                }
            }
        }

        static let framesPerSecond = 20
        static let frameCount = 150

        let start: Date
        // A nil duration selects the original flight experiment.
        let fontTestDuration: TimeInterval?
        var comparison: Comparison?
        var clockStyle: ClockStyle?

        var testName: String {
            comparison?.rawValue ?? clockStyle?.rawValue ?? (fontTestDuration == nil ? "flight" : "wallpaper")
        }

        var alignsToMinute: Bool {
            clockStyle == .allFlaps || clockStyle == .mechanicalFlaps
        }

        var usesFlapClock: Bool {
            clockStyle == .flapBurst || alignsToMinute
        }

        // Anchor the face and every burst gate to the same wall-clock minute.
        // Keep the actual request time for eight-hour expiry and cleanup.
        var displayedInterval: Range<Date> {
            guard alignsToMinute else { return start..<end }
            let minute = Calendar.current.dateInterval(of: .minute, for: start)?.start ?? start
            return minute..<minute.addingTimeInterval(10 * 3_600)
        }

        var flightStart: Date { start.addingTimeInterval(10) }
        var end: Date {
            if let fontTestDuration { return start.addingTimeInterval(fontTestDuration) }
            return frameBoundary(Self.frameCount)
        }

        func frameBoundary(_ index: Int) -> Date {
            flightStart.addingTimeInterval(Double(index) / Double(Self.framesPerSecond))
        }
    }
}
