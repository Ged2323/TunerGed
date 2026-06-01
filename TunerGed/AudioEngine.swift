import AVFoundation
import Accelerate

@Observable
final class AudioEngine {
    private(set) var detectedFrequency: Float? = nil
    private(set) var isRunning = false

    private let engine = AVAudioEngine()
    private let bufferSize: AVAudioFrameCount = 2048
    private var ptrack: ZenPTrack?
    private var pitchHistory: [Float] = []
    private var observers: [NSObjectProtocol] = []
    private var debugCount = 0

    func start() throws {
        guard !isRunning else { return }
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: .mixWithOthers)
        try session.setActive(true)

        try startEngine()
        registerObservers()
    }

    func stop() {
        guard isRunning else { return }
        removeObservers()
        stopEngine()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    // MARK: - Private

    private func startEngine() throws {
        let inputNode = engine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        let sr = format.sampleRate

        ptrack = ZenPTrack(sampleRate: sr, hopSize: 2048, peakCount: 20)
        pitchHistory.removeAll()

        inputNode.installTap(onBus: 0, bufferSize: bufferSize, format: format) { [weak self] buffer, _ in
            self?.process(buffer: buffer)
        }

        engine.prepare()
        try engine.start()
        isRunning = true
    }

    private func stopEngine() {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        isRunning = false
        ptrack = nil
        pitchHistory.removeAll()
        DispatchQueue.main.async { self.detectedFrequency = nil }
    }

    private func registerObservers() {
        let nc = NotificationCenter.default

        // Route change: headphones in/out, Bluetooth, speaker
        let routeObs = nc.addObserver(forName: AVAudioSession.routeChangeNotification,
                                      object: nil, queue: .main) { [weak self] notification in
            guard let self else { return }
            let reason = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt ?? 0
            guard AVAudioSession.RouteChangeReason(rawValue: reason) != .categoryChange else { return }
            self.handleRouteChange()
        }

        // Interruption: phone call, Siri, other app takes audio
        let interruptObs = nc.addObserver(forName: AVAudioSession.interruptionNotification,
                                          object: nil, queue: .main) { [weak self] notification in
            guard let self else { return }
            guard let typeVal = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: typeVal) else { return }
            if type == .began {
                self.stopEngine()
            } else {
                self.handleRouteChange()
            }
        }

        observers = [routeObs, interruptObs]
    }

    private func removeObservers() {
        observers.forEach { NotificationCenter.default.removeObserver($0) }
        observers.removeAll()
    }

    private func handleRouteChange() {
        stopEngine()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            try? self?.startEngine()
        }
    }

    private func process(buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData else { return }
        let frameLength = Int(buffer.frameLength)
        guard frameLength > 0 else { return }

        let channelCount = Int(buffer.format.channelCount)
        var mono = [Float](repeating: 0, count: frameLength)
        for ch in 0..<channelCount {
            let src = channelData[ch]
            let chSamples = Array(UnsafeBufferPointer(start: src, count: frameLength))
            vDSP_vadd(mono, 1, chSamples, 1, &mono, 1, vDSP_Length(frameLength))
        }
        if channelCount > 1 {
            var divisor = Float(channelCount)
            vDSP_vsdiv(mono, 1, &divisor, &mono, 1, vDSP_Length(frameLength))
        }

        var rms: Float = 0
        vDSP_rmsqv(mono, 1, &rms, vDSP_Length(frameLength))

        let threshold: Float = 0.002

        guard rms > threshold else {
            pitchHistory.removeAll()
            DispatchQueue.main.async { self.detectedFrequency = nil }
            return
        }

        guard var pt = ptrack else { return }
        var pitch: Double = 0
        var amplitude: Double = 0
        for sample in mono {
            pt.compute(bufferValue: sample, pitch: &pitch, amplitude: &amplitude)
        }
        ptrack = pt

        guard amplitude > 0.01, pitch > 20 else {
            DispatchQueue.main.async { self.detectedFrequency = nil }
            return
        }

        if pitchHistory.count >= 3 {
            let currentMedian = pitchHistory.sorted()[pitchHistory.count / 2]
            let centsDiff = abs(1200.0 * log2(Double(pitch) / Double(currentMedian)))
            if centsDiff > 100 { pitchHistory.removeAll() }
        }
        pitchHistory.append(Float(pitch))
        if pitchHistory.count > 5 { pitchHistory.removeFirst() }
        let median = pitchHistory.sorted()[pitchHistory.count / 2]

        print("[Pitch] raw=\(String(format:"%.2f", pitch))Hz  median=\(String(format:"%.2f", median))Hz  amp=\(String(format:"%.3f", amplitude))  rms=\(String(format:"%.4f", rms))")

        DispatchQueue.main.async { self.detectedFrequency = median }
    }
}
