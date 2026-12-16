import Foundation
import Speech
import AVFoundation

class VoiceSearchManager: ObservableObject {
    @Published var isRecording = false
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "vi-VN"))
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()
    
    func toggleRecording(onResult: @escaping (String, Bool) -> Void) {
        if isRecording {
            stopRecording()
            return
        }
        // Xin đồng thời cả 2 quyền: Quyền Micro & Quyền Nhận diện giọng nói
        AVAudioSession.sharedInstance().requestRecordPermission { micGranted in
            guard micGranted else { return }
            SFSpeechRecognizer.requestAuthorization { speechStatus in
                DispatchQueue.main.async {
                    guard speechStatus == .authorized else { return }
                    self.startRecording(onResult: onResult)
                }
            }
        }
    }
    
    private func startRecording(onResult: @escaping (String, Bool) -> Void) {
        stopRecording()
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker, .allowBluetooth])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch { return }
        
        request = SFSpeechAudioBufferRecognitionRequest()
        guard let request = request else { return }
        request.shouldReportPartialResults = true
        
        let inputNode = audioEngine.inputNode
        inputNode.removeTap(onBus: 0)
        let format = inputNode.outputFormat(forBus: 0)
        guard format.sampleRate > 0 else { return }
        
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }
        
        audioEngine.prepare()
        do {
            try audioEngine.start()
            isRecording = true
        } catch {
            stopRecording()
            return
        }
        
        task = recognizer?.recognitionTask(with: request) { result, error in
            if let result = result {
                let text = result.bestTranscription.formattedString
                DispatchQueue.main.async {
                    onResult(text, result.isFinal)
                    if result.isFinal { self.stopRecording() }
                }
            } else if error != nil {
                DispatchQueue.main.async { self.stopRecording() }
            }
        }
    }
    
    func stopRecording() {
        if audioEngine.isRunning { audioEngine.stop() }
        audioEngine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil
        isRecording = false
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback, options: [.mixWithOthers])
    }
}
