import ActivityKit
import Foundation
import OSLog

nonisolated struct AirplaneLiveActivityAttributes: ActivityAttributes {
    static let logger = Logger(subsystem: "com.rowan.TheKitchenClock", category: "AirplaneTest")

    nonisolated struct ContentState: Codable, Hashable {
        enum ClockStyle: String, Codable {
            case wallpaper
            case splitFlap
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
