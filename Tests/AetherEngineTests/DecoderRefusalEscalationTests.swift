import Foundation
import AVFoundation
import Testing
@testable import AetherEngine

/// A loopback item death that AVPlayer reports as -11855 'Cannot Decode' skips the #93 revive
/// reloads and goes straight to the AE#561 software rebuild: reloading the same bytes is refused
/// the same way every time.
@Suite("Decoder refusal skips the item revive", .timeLimit(.minutes(3)))
struct DecoderRefusalEscalationTests {

    @Test("-11855 'Cannot Decode' is a decoder refusal")
    func cannotDecodeIsARefusal() {
        #expect(NativeAVPlayerHost.isDecoderRefusal(NSError(domain: AVFoundationErrorDomain, code: -11855)))
    }

    @Test("other item deaths keep the revive")
    func otherDeathsAreNot() {
        #expect(!NativeAVPlayerHost.isDecoderRefusal(NSError(domain: AVFoundationErrorDomain, code: -11800)))
        #expect(!NativeAVPlayerHost.isDecoderRefusal(NSError(domain: "CoreMediaErrorDomain", code: -12889)))
        #expect(!NativeAVPlayerHost.isDecoderRefusal(nil))
    }
}
