import Testing
@testable import AetherEngine

/// E-AC-3 whose syncframes carry fewer than six blocks bridges instead of stream-copying: Apple's
/// decoder starts such a stream only on some of its frames, so a resume decided by where it landed
/// whether the item died with -11855 'Cannot Decode'.
@Suite("E-AC-3 short-frame bridge", .timeLimit(.minutes(3)))
struct EAC3ShortFrameBridgeTests {

    private func samples(_ bytes: [UInt8]) -> Int32? {
        bytes.withUnsafeBytes { HLSVideoEngine.eac3SamplesPerFrame($0) }
    }

    @Test("3-block frames bridge")
    func threeBlockFramesBridge() {
        #expect(HLSVideoEngine.eac3ShortFramesRequireBridge(profile: -99, frameSize: 768))
        #expect(HLSVideoEngine.eac3ShortFramesRequireBridge(profile: -99, frameSize: 256))
    }

    @Test("6-block frames stream-copy")
    func sixBlockFramesStreamCopy() {
        #expect(!HLSVideoEngine.eac3ShortFramesRequireBridge(profile: -99, frameSize: 1536))
    }

    @Test("an unread frame size keeps stream copy")
    func unknownFrameSizeStreamCopies() {
        #expect(!HLSVideoEngine.eac3ShortFramesRequireBridge(profile: -99, frameSize: 0))
    }

    @Test("JOC keeps stream copy, so Atmos objects survive")
    func jocKeepsStreamCopy() {
        #expect(!HLSVideoEngine.eac3ShortFramesRequireBridge(profile: 30, frameSize: 768))
    }

    // The first syncframe of the 5.1 1280 kbps track that failed to resume: numblkscod 2, bsid 16.
    @Test("a 3-block syncframe reads as 768 samples")
    func threeBlockSyncframe() { #expect(samples([0x0B, 0x77, 0x04, 0xFF, 0x2F, 0x87]) == 768) }

    @Test("a 6-block syncframe reads as 1536 samples")
    func sixBlockSyncframe() { #expect(samples([0x0B, 0x77, 0x04, 0xFF, 0x3F, 0x87]) == 1536) }

    @Test("fscod 3 (reduced sample rate) is always six blocks")
    func reducedSampleRateIsSixBlocks() { #expect(samples([0x0B, 0x77, 0x04, 0xFF, 0xEF, 0x87]) == 1536) }

    @Test("AC-3 and non-syncframes read as nil")
    func ac3OrGarbageIsNil() {
        #expect(samples([0x0B, 0x77, 0x04, 0xFF, 0x2F, 0x40]) == nil)  // bsid 8: AC-3
        #expect(samples([0x00, 0x00, 0x04, 0xFF, 0x2F, 0x87]) == nil)
        #expect(samples([0x0B, 0x77]) == nil)
    }
}
