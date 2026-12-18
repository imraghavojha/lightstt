import XCTest

@testable import LightTTS

final class MediaKeyPlaybackTests: XCTestCase {
    func testReadbackRequiresExplicitStateAndTracksProcessAndItem() {
        func decode(_ json: String) -> PlayerSnapshot {
            MediaKeyPlayback.decode(Data(json.utf8)) {
                $0 == "player" ? ["player", "42", "launch"] : nil
            }
        }
        let first = decode(#"{"bundle":"player","pid":42,"playing":true,"item":"one"}"#)
        guard case .player(let identity, true) = first else { return XCTFail() }
        XCTAssertEqual(
            decode(#"{"bundle":"player","pid":42,"playing":false,"item":"one"}"#),
            .player(identity: identity, playing: false))
        XCTAssertNotEqual(
            first, decode(#"{"bundle":"player","pid":42,"playing":true,"item":"two"}"#))
        XCTAssertNotEqual(
            first, decode(#"{"bundle":"player","pid":43,"playing":true,"item":"one"}"#))
        for invalid in [
            "{}", #"{"bundle":"player","pid":42,"item":"one"}"#,
            #"{"bundle":"player","pid":42,"playing":true,"item":""}"#,
            #"{"bundle":"missing","pid":42,"playing":true,"item":"one"}"#,
        ] {
            XCTAssertEqual(decode(invalid), .unavailable)
        }
    }

    func testNewContentIdentifierKeepsTheSameTrack() {
        func decode(_ item: String, playing: Bool, title: String = "Song") -> PlayerSnapshot {
            let json =
                #"{"bundle":"player","pid":42,"playing":\#(playing),"item":"\#(item)","#
                + #""unique":"","title":"\#(title)","artist":"Artist","album":""}"#
            return MediaKeyPlayback.decode(Data(json.utf8)) { [$0, "42", "launch"] }
        }
        guard case .player(let identity, true) = decode("before", playing: true) else {
            return XCTFail()
        }
        XCTAssertEqual(
            decode("after", playing: false), .player(identity: identity, playing: false))
        XCTAssertNotEqual(
            decode("before", playing: false, title: "Next"),
            .player(identity: identity, playing: false))
    }
}
