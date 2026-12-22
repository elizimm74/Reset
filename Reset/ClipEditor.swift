import SwiftUI
import AVFoundation

// Keep AVAudioPlayer startup and teardown off the main thread.
private actor PreviewEngine {
    enum Source:Sendable {
        case file(URL)
        case audio(Data)
    }
    func play(_ source:Source, update:@MainActor @Sendable (Double) -> Void) async throws {
        try Task.checkCancellation()
        let player:AVAudioPlayer
        switch source {
        case .file(let url): player = try AVAudioPlayer(contentsOf:url)
        case .audio(let data): player = try AVAudioPlayer(data:data)
        }
        try Task.checkCancellation()
        guard player.play() else {throw SoundImportError.unreadable}
        defer {player.stop()}
        while player.isPlaying {
            try Task.checkCancellation()
            await update(player.currentTime/max(0.01,player.duration))
            try await Task.sleep(for:.milliseconds(50))
        }
    }
}

@MainActor final class SoundPreview:ObservableObject {
    @Published private(set) var active:String?
    @Published private(set) var fraction = 0.0
    @Published private(set) var failed = false
    private var task:Task<Void,Never>?
    private let engine = PreviewEngine()

    func stop() {
        task?.cancel()
        task = nil
        active = nil
        fraction = 0
        failed = false
    }
    func toggle(_ url:URL) { toggle(.file(url),key:url.lastPathComponent) }
    func toggle(_ data:Data) { toggle(.audio(data),key:"clip") }

    private func toggle(_ source:PreviewEngine.Source,key:String) {
        let alreadyPlaying = active == key
        stop()
        guard !alreadyPlaying else {return}
        active = key
        task = Task { [weak self,engine] in
            do {
                try await engine.play(source) { [weak self] progress in
                    guard !Task.isCancelled, self?.active == key else {return}
                    self?.fraction = progress
                }
            } catch {
                if !Task.isCancelled {self?.failed = true}
            }
            guard !Task.isCancelled else {return}
            self?.active = nil
            self?.fraction = 0
        }
    }
}

private struct ClipRange:Equatable {
    let start:Double
    let length:Double
}

struct ClipEditor:View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @EnvironmentObject private var store:Store
    @StateObject private var preview = SoundPreview()
    @State private var importer = AudioImporter()
    let document:AudioDocument
    let onSave:(ImportedSound) -> Void

    @State private var name = ""
    @State private var seconds:Double = 0
    @State private var start:Double = 0
    @State private var length = SoundClip.maxSeconds
    @State private var prepared:SoundClip?
    @State private var preparedRange:ClipRange?
    @State private var error:String?
    @State private var saving = false
    @FocusState private var typing:Bool
    private var maxLength:Double {min(SoundClip.maxSeconds,seconds-start)}
    private var range:ClipRange {ClipRange(start:start,length:min(maxLength,length))}
    private var clip:SoundClip? {preparedRange == range ? prepared:nil}

    private func stamp(_ seconds:Double) -> String {
        let ticks = Int((seconds*10).rounded())
        return String(format:"%d:%02d.%d",ticks/600,ticks%600/10,ticks%10)
    }
    var body:some View {
        NavigationStack {
            ScrollView(showsIndicators:false) {
                VStack(spacing:20) {
                    Text("Trim your sound").font(.display(30))
                    TextField("Sound name",text:$name).focused($typing)
                        .font(.label(18,.bold)).multilineTextAlignment(.center)
                        .submitLabel(.done).tile().accessibilityLabel("Sound name")
                        .onChange(of:name) { _,value in name = String(value.prefix(42)) }
                    if seconds > 0 {
                        VStack(spacing:10) {
                            waveform
                            HStack {
                                Text(stamp(start))
                                Spacer()
                                Text(stamp(start+range.length))
                            }.font(.label(13,.semibold)).monospacedDigit().foregroundStyle(Color.ash)
                        }.padding(16).background(Color.panel,in:RoundedRectangle(cornerRadius:20))
                        Button {
                            typing = false
                            if let clip {preview.toggle(clip.audio)}
                        } label:{
                            Label(preview.active == nil ? "Preview clip":"Stop preview",
                                  systemImage:preview.active == nil ? "play.fill":"stop.fill")
                                .font(.label(16,.bold)).frame(minHeight:44).padding(.horizontal,24)
                                .foregroundStyle(Color.paper).background(Color.leaf,in:RoundedRectangle(cornerRadius:12))
                        }.disabled(clip == nil).opacity(clip == nil ? 0.45:1)
                        if seconds > 1 {
                            controls
                        }
                        Text("Choose up to 29 seconds. Reset saves a copy on this iPhone and leaves your original untouched.")
                            .font(.label(14)).foregroundStyle(Color.ash)
                    } else if error == nil {
                        ProgressView("Opening audio…").padding(.top,18)
                    }
                    if let error {
                        Text(error).foregroundStyle(Landscape.dawn.accent).font(.label(15))
                    }
                    if preview.failed {
                        Text("Couldn’t play the preview. Check your audio output and try again.").font(.label(14))
                    }
                }.frame(maxWidth:.infinity).padding(20)
            }.scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge:.bottom) {
                if !typing {
                    Action(title:saving ? "Saving…":"Use sound",icon:"checkmark",
                           enabled:clip != nil && !saving && !name.clean.isEmpty) {save()}
                        .padding(.horizontal,20).padding(.vertical,10).background(Color.paper)
                }
            }
            .background(Color.paper).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement:.cancellationAction) {
                    Button("Cancel",systemImage:"xmark") {dismiss()}.labelStyle(.iconOnly).disabled(saving)
                }
                ToolbarItem(placement:.principal) {
                    Text("New sound").small(15).foregroundStyle(Color.leaf)
                }
            }
        }.multilineTextAlignment(.center).interactiveDismissDisabled(saving)
        .task {
            name = ImportedSound.title(document.url.deletingPathExtension().lastPathComponent)
            do {seconds = try await importer.duration(of:document)}
            catch { self.error = error.localizedDescription }
        }
        .task(id:range) {
            guard seconds > 0 else {return}
            let requested = range
            preview.stop()
            error = nil
            do {
                try await Task.sleep(for:.milliseconds(170))
                let next = try await importer.render(document,start:requested.start,length:requested.length)
                try Task.checkCancellation()
                prepared = next
                preparedRange = requested
            } catch {
                if !Task.isCancelled {self.error = error.localizedDescription}
            }
        }
        .onChange(of:phase) {if phase != .active {preview.stop()}}
        .onDisappear {preview.stop()}
    }

    private var waveform:some View {
        ZStack {
            if let clip {
                Canvas { context,size in
                    let step = size.width/CGFloat(clip.peaks.count)
                    for (i,value) in clip.peaks.enumerated() {
                        let height = max(3,CGFloat(value)*size.height)
                        let rect = CGRect(x:CGFloat(i)*step,y:(size.height-height)/2,width:max(1.5,step*0.62),height:height)
                        let color = Double(i)/Double(clip.peaks.count) < preview.fraction ? Color.violet:Color.leaf
                        context.fill(Path(roundedRect:rect,cornerRadius:2),with:.color(color))
                    }
                }.accessibilityHidden(true)
            } else if error == nil {
                ProgressView()
            } else {
                Image(systemName:"waveform.slash").foregroundStyle(Color.ash).font(.title)
            }
        }.frame(maxWidth:.infinity).frame(height:72)
    }

    private var controls:some View {
        VStack(spacing:12) {
            HStack {
                Text("Start")
                Spacer()
                Button {start = max(0,start-1)} label:{
                    Image(systemName:"minus").frame(width:44,height:44)
                }.accessibilityLabel("One second earlier").disabled(start == 0)
                Text(stamp(start)).monospacedDigit().foregroundStyle(Color.leaf)
                Button {start = min(seconds-1,start+1)} label:{
                    Image(systemName:"plus").frame(width:44,height:44)
                }.accessibilityLabel("One second later").disabled(start >= seconds-1)
            }
            Slider(value:$start,in:0...(seconds-1)).accessibilityLabel("Clip start").accessibilityValue(stamp(start))
            if maxLength > 1 {
                HStack {
                    Text("Length")
                    Spacer()
                    Text("\(range.length,specifier:"%.1f") s").monospacedDigit().foregroundStyle(Color.leaf)
                }
                Slider(value:Binding(get:{range.length},set:{length = $0}),in:1...maxLength)
                    .accessibilityLabel("Clip length").accessibilityValue("\(range.length,specifier:"%.1f") seconds")
            }
        }.font(.label(16,.semibold)).tint(.leaf).disabled(saving)
    }

    private func save() {
        guard let clip, !saving else {return}
        saving = true
        preview.stop()
        let directory = store.soundDirectory
        let title = name
        Task {
            do {
                let sound = try await Task.detached(priority:.userInitiated) {
                    try clip.save(named:title,in:directory)
                }.value
                store.data.sounds = [sound] + store.sounds
                onSave(sound)
                dismiss()
            } catch {
                saving = false
                self.error = "Couldn’t save this clip. \(error.localizedDescription)"
            }
        }
    }
}
