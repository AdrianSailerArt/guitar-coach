import AVFoundation
import CoreAudio
import GuitarCore

enum MicrophoneStatus: Equatable {
    case starting, listening, denied, noDevice
    case failed(String)
}

struct InputDevice: Identifiable, Hashable {
    let id: String
    let name: String
}

/// Liest das gewählte Mikrofon und liefert Auswertungen auf dem Main-Thread. Es wird nichts gespeichert.
final class Microphone: NSObject, AVCaptureAudioDataOutputSampleBufferDelegate {
    private static let sampleRate = 48_000.0

    var onFrame: ((AnalysisFrame) -> Void)?
    var onStatus: ((MicrophoneStatus) -> Void)?
    /// Meldet verfügbare Mikrofone und das benutzte.
    var onDevices: (([InputDevice], String?) -> Void)?
    var preferredDevice: String?

    /// Vor dem ersten Start darf auch ein neues Gerät keine Frage nach dem Zugriff auslösen.
    private var isStarted = false

    private let session = AVCaptureSession()
    private let output = AVCaptureAudioDataOutput()
    /// Sitzung und Auswertung laufen nur auf dieser Queue.
    private let queue = DispatchQueue(label: "guitar-coach.audio", qos: .userInteractive)
    private var analyzer = AudioAnalyzer(sampleRate: Microphone.sampleRate)

    override init() {
        super.init()
        output.audioSettings = [
            AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: Self.sampleRate, AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 32, AVLinearPCMIsFloatKey: true,
            AVLinearPCMIsBigEndianKey: false, AVLinearPCMIsNonInterleaved: false,
        ]
        output.setSampleBufferDelegate(self, queue: queue)
        for name in [AVCaptureDevice.wasConnectedNotification, AVCaptureDevice.wasDisconnectedNotification] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                guard let self, isStarted else { return }
                start()
            }
        }
    }

    func start() {
        isStarted = true
        onStatus?(.starting)
        AVCaptureDevice.requestAccess(for: .audio) { granted in
            DispatchQueue.main.async { granted ? self.connect() : self.onStatus?(.denied) }
        }
    }

    private func connect() {
        let devices = AVCaptureDevice.DiscoverySession(deviceTypes: [.microphone], mediaType: .audio, position: .unspecified).devices
        // Bluetooth-Kopfhörer filtern auf Sprache, deshalb ist das eingebaute Mikrofon die Vorgabe.
        let device = devices.first { $0.uniqueID == preferredDevice }
            ?? devices.first { UInt32(bitPattern: $0.transportType) == kAudioDeviceTransportTypeBuiltIn }
            ?? AVCaptureDevice.default(for: .audio)
        onDevices?(devices.map { InputDevice(id: $0.uniqueID, name: $0.localizedName) }, device?.uniqueID)
        guard let device else {
            onStatus?(.noDevice)
            return
        }
        queue.async { [self] in
            let status = open(device)
            DispatchQueue.main.async { self.onStatus?(status) }
        }
    }

    private func open(_ device: AVCaptureDevice) -> MicrophoneStatus {
        do {
            let input = try AVCaptureDeviceInput(device: device)
            session.beginConfiguration()
            session.inputs.forEach(session.removeInput)
            guard session.canAddInput(input), session.outputs.contains(output) || session.canAddOutput(output) else {
                session.commitConfiguration()
                return .failed(tr("\(device.localizedName) lässt sich nicht öffnen.", "\(device.localizedName) can’t be opened."))
            }
            session.addInput(input)
            if !session.outputs.contains(output) { session.addOutput(output) }
            session.commitConfiguration()
        } catch {
            return .failed(error.localizedDescription)
        }
        analyzer = AudioAnalyzer(sampleRate: Self.sampleRate)
        if !session.isRunning { session.startRunning() }
        return session.isRunning ? .listening : .failed(tr("\(device.localizedName) liefert keinen Ton.", "\(device.localizedName) delivers no sound."))
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let block = CMSampleBufferGetDataBuffer(sampleBuffer) else { return }
        let bytes = CMBlockBufferGetDataLength(block)
        var samples = [Float](repeating: 0, count: bytes / MemoryLayout<Float>.size)
        guard CMBlockBufferCopyDataBytes(block, atOffset: 0, dataLength: bytes, destination: &samples) == kCMBlockBufferNoErr else { return }
        // Auf die Uhr der Anzeige umrechnen, damit Ton und Bild vergleichbar sind.
        let host = CMClockGetHostTimeClock()
        let captured = CMSyncConvertTime(CMSampleBufferGetPresentationTimeStamp(sampleBuffer),
                                         from: session.synchronizationClock ?? host, to: host)
        let frames = analyzer.process(samples, startTime: captured.isNumeric ? captured.seconds : nil)
        DispatchQueue.main.async { frames.forEach { self.onFrame?($0) } }
    }
}
