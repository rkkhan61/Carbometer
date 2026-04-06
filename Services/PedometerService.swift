import Foundation
import CoreMotion

// MARK: - PedometerService
//
// Wraps CMPedometer to provide today's step count.
// No HealthKit dependency — CoreMotion only.
//
// Requires NSMotionUsageDescription in Info.plist.

@MainActor
final class PedometerService: ObservableObject {

    enum StepState: Equatable {
        case loading
        case unavailable   // device doesn't support step counting
        case denied        // user denied motion access
        case counted(Int)  // successful read
    }

    @Published private(set) var stepState: StepState = .loading

    private let pedometer = CMPedometer()

    init() {
        guard CMPedometer.isStepCountingAvailable() else {
            stepState = .unavailable
            return
        }
        refresh()
    }

    /// Re-queries today's steps from midnight to now.
    func refresh() {
        let start = Calendar.current.startOfDay(for: Date())
        pedometer.queryPedometerData(from: start, to: Date()) { [weak self] data, error in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if error != nil {
                    // Any error (auth denied, restricted, etc.) — show denied state
                    self.stepState = .denied
                    return
                }
                self.stepState = .counted(data?.numberOfSteps.intValue ?? 0)
            }
        }
    }
}
