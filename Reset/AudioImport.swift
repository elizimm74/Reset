import Foundation
import AVFoundation
import AudioToolbox

struct ImportedSound: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    let duration: Double

    static var directory: URL {
        URL.libraryDirectory.appending(path:"Sounds",directoryHint:.isDirectory)
    }
    var file: String { "reset-\(id.uuidString).wav" }
    func url(in directory:URL) -> URL { directory.appending(path:file) }

    static func title(_ input:String) -> String {
        let name = input.split(whereSeparator:\.isWhitespace).joined(separator:" ")
        return name.isEmpty ? "My sound" : String(name.prefix(42))
    }
}

enum SoundImportError: LocalizedError {
    case unreadable, empty, silent, inUse
    var errorDescription: String? {
        switch self {
        case .unreadable: "Can’t read this audio. Try an unprotected MP3, M4A, WAV or AIFF file from Files."
        case .empty: "This file has no playable audio. Choose another file."
        case .silent: "This part is silent. Try a different start time or audio file."
        case .inUse: "This is your saved sound. Save another choice before deleting it."
        }
    }
}

struct SoundClip: Sendable {
    // Keep the same file usable for both AlarmKit and local notifications.
    static let maxSeconds: Double = 29
    let audio: Data
    let peaks: [Float]
    let duration: Double

    func save(named name:String, in directory:URL) throws -> ImportedSound {
        let sound = ImportedSound(id:UUID(),name:ImportedSound.title(name),duration:duration)
        try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
        try audio.write(to:sound.url(in:directory),options:[.atomic,.completeFileProtectionUntilFirstUserAuthentication])
        return sound
    }
}

// The picker grants access to the original only for the lifetime of the editor.
// The library stores a short decoded clip, never a bookmark to the original.
final class AudioDocument: Identifiable, Sendable {
    let id = UUID()
    let url:URL
    private let scoped:Bool
    init(url:URL) {
        self.url = url
        scoped = url.startAccessingSecurityScopedResource()
    }
    deinit {
        if scoped { url.stopAccessingSecurityScopedResource() }
    }

    fileprivate func read<T>(_ operation:(URL) throws -> T) throws -> T {
        var coordinationError:NSError?
        var result:Result<T,Error>?
        NSFileCoordinator().coordinate(readingItemAt:url,options:.withoutChanges,error:&coordinationError) { file in
            result = Result { try operation(file) }
        }
        if let coordinationError { throw coordinationError }
        guard let result else {throw SoundImportError.unreadable}
        return try result.get()
    }
}

// Decoding and file-provider I/O may block. Serialize work away from the UI
// and seek to the selection so even a long recording uses bounded memory.
actor AudioImporter {
    private let rate = 44_100.0
    func duration(of source:AudioDocument) throws -> Double {
        try source.read { file in
            guard let audio = try? AVAudioFile(forReading:file) else {throw SoundImportError.unreadable}
            let seconds = Double(audio.length) / audio.fileFormat.sampleRate
            guard seconds.isFinite, seconds > 0 else {throw SoundImportError.empty}
            return seconds
        }
    }

    func render(_ source:AudioDocument, start:Double, length:Double) throws -> SoundClip {
        try Task.checkCancellation()
        guard start.isFinite, start >= 0, length.isFinite, length > 0 else {throw SoundImportError.empty}
        return try source.read { file in
            var handle:ExtAudioFileRef?
            guard ExtAudioFileOpenURL(file as CFURL,&handle) == noErr, let handle else {
                throw SoundImportError.unreadable
            }
            defer { ExtAudioFileDispose(handle) }

            var input = AudioStreamBasicDescription()
            var size = UInt32(MemoryLayout.size(ofValue:input))
            guard ExtAudioFileGetProperty(handle,kExtAudioFileProperty_FileDataFormat,&size,&input) == noErr,
                  input.mSampleRate > 0,
                  start * input.mSampleRate < Double(Int64.max),
                  let format = AVAudioFormat(commonFormat:.pcmFormatInt16,sampleRate:rate,channels:1,interleaved:true),
                  ExtAudioFileSetProperty(handle,kExtAudioFileProperty_ClientDataFormat,size,format.streamDescription) == noErr
            else { throw SoundImportError.unreadable }

            if start > 0, ExtAudioFileSeek(handle,Int64(start * input.mSampleRate)) != noErr {
                throw SoundImportError.unreadable
            }
            let limit = Int((min(length,SoundClip.maxSeconds)*rate).rounded())
            guard limit > 0, let buffer = AVAudioPCMBuffer(pcmFormat:format,frameCapacity:8192) else {
                throw SoundImportError.empty
            }
            let temporary = FileManager.default.temporaryDirectory.appending(path:UUID().uuidString+".wav")
            defer {try? FileManager.default.removeItem(at:temporary)}
            var peaks = [Float](repeating:0,count:72)
            var count = 0
            do {
                let output = try AVAudioFile(forWriting:temporary,settings:format.settings,commonFormat:.pcmFormatInt16,interleaved:true)
                while count < limit {
                    try Task.checkCancellation()
                    var frames = UInt32(min(limit-count,Int(buffer.frameCapacity)))
                    buffer.frameLength = frames
                    guard ExtAudioFileRead(handle,&frames,buffer.mutableAudioBufferList) == noErr,
                          let samples = buffer.int16ChannelData?[0] else {throw SoundImportError.unreadable}
                    if frames == 0 {break}
                    buffer.frameLength = frames
                    for i in 0..<Int(frames) {
                        let bin = (count+i) * peaks.count / limit
                        peaks[bin] = max(peaks[bin], abs(Float(samples[i]))/32768)
                    }
                    try output.write(from:buffer)
                    count += Int(frames)
                }
            }
            guard count > 0 else {throw SoundImportError.empty}
            guard let maxPeak = peaks.max(), maxPeak > 0 else {throw SoundImportError.silent}
            try Task.checkCancellation()
            let bytes = try Data(contentsOf:temporary)
            return SoundClip(audio:bytes,peaks:peaks.map { sqrt($0/maxPeak) },duration:Double(count)/rate)
        }
    }
}

extension Profile {
    mutating func choose(_ tone:Tone?) {
        self.tone = tone
        customSoundID = nil
    }

    mutating func choose(_ sound:ImportedSound) {
        customSoundID = sound.id
        tone = nil
    }
}

extension Store {
    var sounds:[ImportedSound] { data.sounds ?? [] }
    func customSound(for profile:Profile) -> ImportedSound? {
        guard let id = profile.customSoundID else {return nil}
        return sounds.first { $0.id == id }
    }

    func soundFile(for profile:Profile) -> String? {
        guard profile.customSoundID != nil else {return profile.tone?.file}
        guard let sound = customSound(for:profile),
              FileManager.default.fileExists(atPath:sound.url(in:soundDirectory).path) else {return nil}
        return sound.file
    }

    func soundName(for profile:Profile) -> String {
        if profile.customSoundID != nil {
            return soundFile(for:profile) == nil ? "Sound unavailable" : (customSound(for:profile)?.name ?? "My sound")
        }
        return profile.tone?.rawValue ?? "System default"
    }

    func removeSound(_ sound:ImportedSound) throws {
        guard data.active?.customSoundID != sound.id else {throw SoundImportError.inUse}
        let url = sound.url(in:soundDirectory)
        if FileManager.default.fileExists(atPath:url.path) {try FileManager.default.removeItem(at:url)}
        if data.draft.customSoundID == sound.id {data.draft.choose(nil)}
        data.sounds?.removeAll { $0.id == sound.id }
    }
}
