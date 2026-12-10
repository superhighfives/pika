import AppKit
@testable import Pika
import XCTest

/// Every pick sound is a macOS system sound, found by name. A sound macOS drops would make
/// `play()` do nothing, so this catches it.
final class PickSoundTests: XCTestCase {
    func test_everySoundResolves() {
        for sound in PickSound.allCases {
            XCTAssertNotNil(NSSound(named: sound.rawValue), "\(sound.rawValue) isn't a system sound")
        }
    }
}
