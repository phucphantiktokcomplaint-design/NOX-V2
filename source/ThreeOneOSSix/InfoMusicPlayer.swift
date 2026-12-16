import AVFoundation
import Combine
import Foundation

@MainActor
final class InfoMusicPlayer: ObservableObject {
    private struct AudioSessionConfiguration {
        let category: AVAudioSession.Category
        let mode: AVAudioSession.Mode
        let options: AVAudioSession.CategoryOptions
    }

    static let shared = InfoMusicPlayer()

    @Published private(set) var isPlaying = false
    @Published private(set) var message: String?

    private var player: AVQueuePlayer?
    private var looper: AVPlayerLooper?
    private var itemObservation: NSKeyValueObservation?
    private var interruptionObserver: NSObjectProtocol?
    private var previousAudioSessionConfiguration: AudioSessionConfiguration?

    private init() {
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] notification in
            guard
                let rawType = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                AVAudioSession.InterruptionType(rawValue: rawType) == .began
            else {
                return
            }

            Task { @MainActor [weak self] in
                self?.stop(message: "Phát nhạc đã dừng do gián đoạn âm thanh.")
            }
        }
    }

    deinit {
        if let interruptionObserver {
            NotificationCenter.default.removeObserver(interruptionObserver)
        }
    }

    func setEnabled(_ enabled: Bool) {
        if enabled {
            start()
        } else {
            stop()
        }
    }

    private func start() {
        guard !isPlaying else { return }
        message = nil

        guard
            let fileURL = Bundle.main.url(forResource: "nhac", withExtension: "mp4"),
            FileManager.default.fileExists(atPath: fileURL.path)
        else {
            message = "Không tìm thấy tệp nhac.mp4 trong ứng dụng."
            return
        }

        let audioSession = AVAudioSession.sharedInstance()
        let previousConfiguration = AudioSessionConfiguration(
            category: audioSession.category,
            mode: audioSession.mode,
            options: audioSession.categoryOptions
        )
        do {
            try audioSession.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try audioSession.setActive(true)
            previousAudioSessionConfiguration = previousConfiguration

            let item = AVPlayerItem(url: fileURL)
            let queuePlayer = AVQueuePlayer()
            let playerLooper = AVPlayerLooper(player: queuePlayer, templateItem: item)

            player = queuePlayer
            looper = playerLooper
            itemObservation = item.observe(\.status, options: [.new]) { [weak self] observedItem, _ in
                guard observedItem.status == .failed else { return }
                let detail = observedItem.error?.localizedDescription ?? "Định dạng tệp không được hỗ trợ."
                Task { @MainActor [weak self] in
                    self?.stop(message: "Không thể phát nhạc: \(detail)")
                }
            }

            isPlaying = true
            queuePlayer.play()
        } catch {
            releasePlayer()
            message = "Không thể bật phát nhạc: \(error.localizedDescription)"
            do {
                try audioSession.setCategory(
                    previousConfiguration.category,
                    mode: previousConfiguration.mode,
                    options: previousConfiguration.options
                )
                try audioSession.setActive(false, options: .notifyOthersOnDeactivation)
            } catch {
                message = "\(message ?? "") Không thể khôi phục phiên âm thanh: \(error.localizedDescription)"
            }
        }
    }

    private func stop(message: String? = nil) {
        releasePlayer()
        self.message = message

        guard let previousConfiguration = previousAudioSessionConfiguration else { return }
        self.previousAudioSessionConfiguration = nil

        let audioSession = AVAudioSession.sharedInstance()
        do {
            try audioSession.setActive(false, options: .notifyOthersOnDeactivation)
        } catch {
            let detail = "Không thể đóng phiên âm thanh: \(error.localizedDescription)"
            self.message = [message, detail].compactMap { $0 }.joined(separator: " ")
        }
        do {
            try audioSession.setCategory(
                previousConfiguration.category,
                mode: previousConfiguration.mode,
                options: previousConfiguration.options
            )
        } catch {
            let detail = "Không thể khôi phục cấu hình âm thanh trước đó: \(error.localizedDescription)"
            self.message = [self.message, detail].compactMap { $0 }.joined(separator: " ")
        }
    }

    private func releasePlayer() {
        itemObservation?.invalidate()
        itemObservation = nil
        looper?.disableLooping()
        player?.pause()
        player?.removeAllItems()
        looper = nil
        player = nil
        isPlaying = false
    }
}
