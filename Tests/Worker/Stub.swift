import Foundation

public struct Model: Codable {
    let name: String
}
enum SpeechError: Error { case model(String) }
