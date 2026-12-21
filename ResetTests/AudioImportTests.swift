import XCTest
import AVFoundation
import UserNotifications
@testable import Reset

final class AudioImportTests:XCTestCase {
    func workspace() throws -> URL {
        let root = FileManager.default.temporaryDirectory.appending(path:UUID().uuidString)
        try FileManager.default.createDirectory(at:root,withIntermediateDirectories:true)
        addTeardownBlock {try? FileManager.default.removeItem(at:root)}
        return root
    }

    func fixture(_ url:URL, seconds:Int, stereo:Bool = false, silent:Bool = false, compressed:Bool = false) throws {
        let channels:AVAudioChannelCount = stereo ? 2:1
        let rate = 48000.0
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate:rate,channels:channels))
        let settings:[String:Any] = compressed ?
            [AVFormatIDKey:kAudioFormatMPEG4AAC, AVSampleRateKey:rate, AVNumberOfChannelsKey:channels,AVEncoderBitRateKey:128000] :
            format.settings
        let file = try AVAudioFile(forWriting:url,settings:settings)
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat:format,frameCapacity:48000))
        buffer.frameLength = 48000
        for ch in 0..<Int(channels) {
            let samples = try XCTUnwrap(buffer.floatChannelData?[ch])
            for n in 0..<Int(buffer.frameLength) {
                samples[n] = silent ? 0 : Float(0.45 * sin(2*Double.pi*440*Double(n)/rate))
            }
        }
        for _ in 0..<seconds {try file.write(from:buffer)}
    }

    func testTrimAndRoundTrip() async throws {
        let folder = try workspace()
        let original = folder.appending(path:"recording.wav")
        try fixture(original,seconds:38,stereo:true)
        let source = AudioDocument(url:original)
        let processor = AudioImporter()
        let duration = try await processor.duration(of:source)
        XCTAssertEqual(duration,38,accuracy:0.01)
        let clip = try await processor.render(source,start:3,length:35)
        XCTAssertEqual(clip.duration,29,accuracy:0.01)
        XCTAssertEqual(clip.peaks.count,72)
        XCTAssertTrue(clip.peaks.contains(1))
        let saved = try clip.save(named:"   My   wake up   ",in:folder)
        try FileManager.default.removeItem(at:original)
        let file = try AVAudioFile(forReading:saved.url(in:folder))
        XCTAssertEqual(file.fileFormat.streamDescription.pointee.mFormatID,kAudioFormatLinearPCM)
        XCTAssertEqual(file.fileFormat.streamDescription.pointee.mBitsPerChannel,16)
        XCTAssertEqual(file.fileFormat.channelCount,1)
        XCTAssertEqual(file.fileFormat.sampleRate,44100)
        let player = try AVAudioPlayer(contentsOf:saved.url(in:folder))
        XCTAssertEqual(player.duration,clip.duration,accuracy:0.01)
        XCTAssertEqual(saved.name,"My wake up")
        XCTAssertEqual(try Data(contentsOf:saved.url(in:folder)),clip.audio)
    }

    func testCompressedRecording() async throws {
        let file = try workspace().appending(path:"Voice memo.m4a")
        try fixture(file,seconds:5,compressed:true)
        let clip = try await AudioImporter().render(AudioDocument(url:file),start:2.25,length:1.5)
        XCTAssertEqual(clip.duration,1.5,accuracy:0.01)
        XCTAssertEqual(try AVAudioPlayer(data:clip.audio).duration,1.5,accuracy:0.01)
    }

    func testBadFileAndSilentClip() async throws {
        let file = try workspace().appending(path:"track.wav")
        try Data("invalid".utf8).write(to:file)
        let processor = AudioImporter()
        let source = AudioDocument(url:file)
        do {
            _ = try await processor.duration(of:source)
            XCTFail("Unreadable file was accepted")
        } catch is SoundImportError {}
        try fixture(file,seconds:2,silent:true)
        do {
            _ = try await processor.render(source,start:0,length:2)
            XCTFail("Silent file was accepted")
        } catch SoundImportError.silent {}
    }

    func testSavedSelectionAndRemoval() async throws {
        let key = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName:key))
        defer { defaults.removePersistentDomain(forName:key) }
        let folder = try workspace()
        let url = try XCTUnwrap(Bundle.main.url(forResource:"Bloom",withExtension:"wav"))
        let clip = try await AudioImporter().render(AudioDocument(url:url),start:1,length:2)
        let a = try clip.save(named:"Rise",in:folder)
        let b = try clip.save(named:"Rise",in:folder)
        XCTAssertNotEqual(a.file,b.file)
        let store = Store(defaults:defaults,soundDirectory:folder)
        var profile = Profile(tone:.orbit)
        store.data.sounds = [a,b]
        profile.choose(a)
        store.commit(profile)
        let restored = Store(defaults:defaults,soundDirectory:folder)
        XCTAssertEqual(restored.sounds,[a,b])
        XCTAssertNil(restored.profile.tone)
        XCTAssertEqual(restored.soundFile(for:restored.profile),a.file)
        XCTAssertEqual(restored.soundName(for:restored.profile),"Rise")
        XCTAssertThrowsError(try restored.removeSound(a))
        let now = Date()
        let session = Session(total:300,day:restored.id,slot:1,remaining:300,started:now.addingTimeInterval(-40))
        let request = try XCTUnwrap(restored.timerAlert(for:session,now:now))
        XCTAssertEqual((request.trigger as? UNTimeIntervalNotificationTrigger)?.timeInterval,260)
        XCTAssertNotNil(request.content.sound)
        profile.choose(Tone.glass)
        restored.commit(profile)
        XCTAssertEqual(restored.soundFile(for:restored.profile),"Glass.wav")
        try restored.removeSound(a)
        XCTAssertFalse(FileManager.default.fileExists(atPath:a.url(in:folder).path))
        XCTAssertTrue(FileManager.default.fileExists(atPath:b.url(in:folder).path))
        profile.choose(b)
        try FileManager.default.removeItem(at:b.url(in:folder))
        restored.commit(profile)
        XCTAssertNil(restored.profile.customSoundID)
        XCTAssertNil(restored.soundFile(for:restored.profile))
        XCTAssertNotNil(restored.notice)
    }
}
