import AVFoundation
import Observation
import SwiftUI
import UIKit

enum CameraStatus {
    case starting, running, denied, unavailable
}

@Observable
final class CameraController: @unchecked Sendable {
    private(set) var status: CameraStatus = .starting

    @ObservationIgnored let session = AVCaptureSession()
    @ObservationIgnored private let queue = DispatchQueue(label: "com.vision.spatialios.camera")
    @ObservationIgnored private var isConfigured = false
    @ObservationIgnored private var wantsRunning = false

    func start() {
        wantsRunning = true
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureAndRun()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    guard let self else { return }
                    if !granted {
                        self.status = .denied
                    } else if self.wantsRunning {
                        self.configureAndRun()
                    }
                }
            }
        default:
            status = .denied
        }
    }

    func stop() {
        wantsRunning = false
        queue.async { [session] in
            if session.isRunning { session.stopRunning() }
        }
    }

    private func configureAndRun() {
        queue.async { [weak self] in
            guard let self else { return }
            if !self.isConfigured {
                guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                      let input = try? AVCaptureDeviceInput(device: device),
                      self.session.canAddInput(input) else {
                    self.publish(.unavailable)
                    return
                }
                self.session.beginConfiguration()
                self.session.sessionPreset = .high
                self.session.addInput(input)
                self.session.commitConfiguration()
                self.isConfigured = true
            }
            if !self.session.isRunning { self.session.startRunning() }
            self.publish(.running)
        }
    }

    private func publish(_ newStatus: CameraStatus) {
        DispatchQueue.main.async { [weak self] in
            self?.status = newStatus
        }
    }
}

private final class PreviewUIView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

    var previewLayer: AVCaptureVideoPreviewLayer? { layer as? AVCaptureVideoPreviewLayer }
}

private struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewUIView {
        let view = PreviewUIView()
        view.previewLayer?.session = session
        view.previewLayer?.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewUIView, context: Context) {}
}

struct CameraPassthroughView: View {
    @State private var camera = CameraController()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.10, green: 0.12, blue: 0.18), .black],
                           startPoint: .top, endPoint: .bottom)

            if camera.status == .running {
                CameraPreview(session: camera.session)
            } else if camera.status != .starting {
                VStack(spacing: 8) {
                    Image(systemName: "video.slash.fill").font(.title)
                    Text(camera.status == .denied
                         ? "Camera access is off. Enable it in Settings to use passthrough."
                         : "No camera is available on this device.")
                        .font(.footnote)
                        .multilineTextAlignment(.center)
                }
                .foregroundStyle(.secondary)
                .padding(40)
                .frame(maxHeight: .infinity, alignment: .top)
                .padding(.top, 40)
            }
        }
        .onAppear { camera.start() }
        .onDisappear { camera.stop() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                camera.start()
            } else if phase == .background {
                camera.stop()
            }
        }
    }
}
