import SwiftUI

@main
struct VisionSpatialApp: App {
    @State private var spatial = SpatialState()
    @State private var motion = MotionEngine()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            SpatialRootView()
                .environment(spatial)
                .environment(motion)
                .preferredColorScheme(.dark)
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active {
                motion.start()
            } else if phase == .background {
                motion.stop()
            }
        }
    }
}
