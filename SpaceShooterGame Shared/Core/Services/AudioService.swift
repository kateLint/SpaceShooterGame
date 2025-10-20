import AVFoundation

final class AudioService {
    static let shared = AudioService()
    private var musicPlayer: AVAudioPlayer?
    private var sfxPlayers: [String: AVAudioPlayer] = [:]

    private init() {}

    func playMusic(named: String, volume: Float = 0.5, loop: Bool = true) {
        guard let url = Bundle.main.url(forResource: named, withExtension: nil) else { return }
        do {
            musicPlayer = try AVAudioPlayer(contentsOf: url)
            musicPlayer?.numberOfLoops = loop ? -1 : 0
            musicPlayer?.volume = volume
            musicPlayer?.play()
        } catch { }
    }

    func stopMusic() { musicPlayer?.stop() }

    func playSFX(named: String, volume: Float = 0.8) {
        if let player = sfxPlayers[named] { player.currentTime = 0; player.play(); return }
        guard let url = Bundle.main.url(forResource: named, withExtension: nil) else { return }
        do {
            let p = try AVAudioPlayer(contentsOf: url)
            p.volume = volume
            p.play()
            sfxPlayers[named] = p
        } catch { }
    }
}


