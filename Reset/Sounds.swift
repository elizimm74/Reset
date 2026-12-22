import SwiftUI
import AlarmKit
import ActivityKit
import UniformTypeIdentifiers
import UserNotifications

enum Tone:String, Codable, CaseIterable {
    case drift = "Drift", bloom = "Bloom", orbit = "Orbit", ripple = "Ripple", pulse = "Pulse", glass = "Glass"
    var file:String {rawValue+".wav"}
}

struct SoundPicker:View {
    @Environment(\.landscapeScene) private var scene
    @Environment(\.scenePhase) private var phase
    @EnvironmentObject private var store:Store
    @Binding var profile:Profile
    @StateObject private var preview = SoundPreview()
    @State private var browse = false
    @State private var document:AudioDocument?
    @State private var deleting:ImportedSound?
    @State private var errorMessage:String?

    private var systemDefault:Bool {profile.tone == nil && profile.customSoundID == nil}
    var body:some View {
        VStack(spacing:9) {
            if #available(iOS 26,*) {
                Toggle("Daily alarm at \(clock(profile.times[0]))",isOn:Binding(
                    get:{profile.wakeAlarm == true},set:{profile.wakeAlarm = $0}))
                    .font(.label(15,.semibold)).tile().tint(scene.accent)
            }
            Text("Choose your sound").headline(24).padding(.top,3)
            Text("Tap to hear it. Tap again to stop.").font(.label(13)).foregroundStyle(Color.ash)
            HStack(spacing:8) {
                Button {
                    preview.stop()
                    browse = true
                } label:{
                    Label("Import audio",systemImage:"folder.badge.plus")
                        .font(.label(15,.bold)).frame(maxWidth:.infinity,minHeight:44)
                        .background(scene.accent.opacity(0.15),in:Capsule()).foregroundStyle(scene.accent)
                }.accessibilityLabel("Import audio").accessibilityHint("Choose an audio file from Files")
                Button {
                    preview.stop()
                    profile.choose(nil)
                } label:{
                    HStack(spacing:6) {
                        if systemDefault {Image(systemName:"checkmark")}
                        Text("System default")
                    }.font(.label(14,.semibold)).frame(maxWidth:.infinity,minHeight:44)
                        .foregroundStyle(systemDefault ? scene.accent:Color.ash)
                }.accessibilityLabel("System default").accessibilityAddTraits(systemDefault ? .isSelected:[])
            }
            if !store.sounds.isEmpty {
                ForEach(store.sounds) { sound in soundRow(sound) }
            }
            builtIn
            if preview.failed {
                Text("Couldn’t preview this sound. Try a different file or check your audio output.")
                    .font(.label(14)).foregroundStyle(Landscape.dawn.accent)
            }
            if profile.customSoundID != nil && store.soundFile(for:profile) == nil {
                Text("This sound is missing. Import it again or choose another.").font(.label(14)).foregroundStyle(Landscape.dawn.accent)
            }
            Text("Your sound also plays for reminders and timers when notifications are on.")
                .font(.label(12)).foregroundStyle(Color.ash)
        }.buttonStyle(Press()).multilineTextAlignment(.center)
        .fileImporter(isPresented:$browse,allowedContentTypes:[.audio],allowsMultipleSelection:false) { result in
            do {
                if let url = try result.get().first { document = AudioDocument(url:url) }
            } catch {
                if (error as? CocoaError)?.code != .userCancelled {errorMessage = error.localizedDescription}
            }
        }
        .sheet(item:$document) { source in
            ClipEditor(document:source) { sound in
                profile.choose(sound)
            }
        }
        .confirmationDialog("Delete this sound?",isPresented:Binding(
            get:{deleting != nil},set:{if !$0 {deleting = nil}}),titleVisibility:.visible,presenting:deleting) { sound in
                Button("Delete sound",role:.destructive) {
                    do {
                        preview.stop()
                        try store.removeSound(sound)
                        if profile.customSoundID == sound.id {profile.choose(nil)}
                    } catch {errorMessage = error.localizedDescription}
                }
                Button("Cancel",role:.cancel) {}
            } message:{ sound in
                Text("“\(sound.name)” will be removed from Reset. Your original file stays in Files.")
            }
        .alert("My sounds",isPresented:Binding(get:{errorMessage != nil},set:{if !$0 {errorMessage = nil}})) {
            Button("OK"){errorMessage = nil}
        } message:{Text(errorMessage ?? "")}
        .onChange(of:phase) { if phase != .active {preview.stop()} }
        .onDisappear {preview.stop()}
    }

    private var builtIn:some View {
        LazyVGrid(columns:Array(repeating:GridItem(.flexible()),count:3),spacing:7){
            ForEach(Tone.allCases,id:\.self) { tone in
                let selected = profile.customSoundID == nil && profile.tone == tone
                let playing = preview.active == tone.file
                Button {
                    profile.choose(tone)
                    if let url = Bundle.main.url(forResource:tone.file,withExtension:nil) {preview.toggle(url)}
                } label:{
                    HStack(spacing:6) {
                        Image(systemName:playing ? "waveform":selected ? "checkmark":"play.fill")
                            .font(.system(size:13,weight:.semibold))
                            .symbolEffect(.variableColor.iterative,isActive:playing)
                        Text(tone.rawValue).small(14)
                    }.frame(maxWidth:.infinity,minHeight:46).foregroundStyle(selected ? Color.night:scene.accent)
                        .background(selected ? scene.accent:Color.panel,in:RoundedRectangle(cornerRadius:15))
                }.accessibilityLabel(tone.rawValue).accessibilityAddTraits(selected ? .isSelected:[])
            }
        }.animation(.snappy,value:profile.tone)
    }

    private func soundRow(_ sound:ImportedSound) -> some View {
        let playing = preview.active == sound.file
        let selected = profile.customSoundID == sound.id
        return HStack(spacing:4) {
            Button {
                let url = sound.url(in:store.soundDirectory)
                guard FileManager.default.fileExists(atPath:url.path) else {
                    errorMessage = "This copy is missing. Import the original again from Files."
                    return
                }
                profile.choose(sound)
                preview.toggle(url)
            } label:{
                HStack(spacing:10) {
                    Image(systemName:playing ? "stop.fill":"play.fill")
                        .font(.system(size:15,weight:.semibold)).frame(width:24)
                    Text(sound.name).font(.label(15,.bold)).lineLimit(2)
                    Spacer(minLength:3)
                    Text("\(sound.duration,specifier:"%.1f")s").font(.label(13,.medium))
                    if selected {Image(systemName:"checkmark.circle.fill")}
                }.padding(.leading,12).frame(minHeight:52)
            }.accessibilityLabel(sound.name).accessibilityHint(playing ? "Stop preview":"Select and preview")
                .accessibilityAddTraits(selected ? .isSelected:[])
            Button {
                if store.data.active?.customSoundID == sound.id {
                    errorMessage = SoundImportError.inUse.localizedDescription
                } else { deleting = sound }
            } label:{
                Image(systemName:"trash").font(.system(size:15)).frame(width:44,height:48)
            }.accessibilityLabel("Delete \(sound.name)")
        }.foregroundStyle(selected ? Color.night:Color.ink)
            .background(selected ? scene.accent:Color.panel,in:RoundedRectangle(cornerRadius:16))
    }
}

struct AlarmSettings:View {
    @EnvironmentObject private var store:Store
    @Environment(\.dismiss) private var dismiss
    @State var profile:Profile

    var body:some View {
        NavigationStack {
            ScrollView(showsIndicators:false) {
                VStack(spacing:14) {
                    MountainHeader(scene:.dawn,caption:"My plan",title:"Alarm & sounds",framing:.compact)
                        .padding(.horizontal,-18)
                    TimeChoice(label:"Wake time",minutes:$profile.times[0],prominent:true)
                    Text("This is also when your movement session starts.").font(.label(13)).foregroundStyle(Color.ash)
                    if !profile.valid {
                        Text("Pick a time that lets you finish moving before your next session.")
                            .font(.label(14)).foregroundStyle(Landscape.dawn.accent)
                    }
                    SoundPicker(profile:$profile)
                }.padding(.horizontal,18).padding(.bottom,16)
            }
            .safeAreaInset(edge:.bottom) {
                Action(title:"Save changes",icon:"checkmark",enabled:profile.valid) {
                    store.commit(profile)
                    dismiss()
                }.padding(.horizontal,18).padding(.vertical,10).background(Color.night)
            }.resetScrollSurface().environment(\.landscapeScene,.dawn)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Landscape.dawn.sky,for:.navigationBar)
            .toolbarBackground(.visible,for:.navigationBar)
            .toolbar {
                ToolbarItem(placement:.cancellationAction) {
                    Button("Cancel",systemImage:"xmark") {dismiss()}.labelStyle(.iconOnly)
                }
            }
        }.multilineTextAlignment(.center)
    }
}


@available(iOS 26,*)
private struct WakeMetadata:AlarmMetadata {}
extension Store {
    func syncWakeAlarm() {
        guard #available(iOS 26,*) else {return}
        Task { @MainActor in
            let manager = AlarmManager.shared
            let id = UUID(uuidString:"B2EB1CB7-2A94-4BBA-A7DF-15397AC194EA")!
            do {
                if profile.wakeAlarm != true {
                    if try manager.alarms.contains(where:{$0.id == id}) {try manager.cancel(id:id)}
                    return
                }
                guard try await manager.requestAuthorization() == .authorized else {
                    data.active?.wakeAlarm = false
                    notice = "Allow alarms for Reset in Settings to use your daily alarm."
                    return
                }
                guard profile.wakeAlarm == true else {return}
                let time = profile.times[0]
                let stop = AlarmButton(text:"Stop",textColor:.white,systemImageName:"stop.fill")
                let presentation = AlarmPresentation(alert:.init(title:"Time to move",stopButton:stop))
                let attributes = AlarmAttributes<WakeMetadata>(presentation:presentation,tintColor:.cyan)
                let schedule = Alarm.Schedule.relative(.init(time:.init(hour:time/60,minute:time%60),repeats:.weekly([.monday,.tuesday,.wednesday,.thursday,.friday,.saturday,.sunday])))
                let sound:AlertConfiguration.AlertSound = soundFile(for:profile).map{.named($0)} ?? .default
                _ = try await manager.schedule(id:id,configuration:.alarm(schedule:schedule,attributes:attributes,sound:sound))
            } catch {
                data.active?.wakeAlarm = (try? manager.alarms.contains(where:{$0.id == id})) ?? false
                notice = "Couldn’t update your alarm. \(error.localizedDescription)"
            }
        }
    }
}

extension Store {
    var resetWeek:[Bool] {
        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for:today)
        let start = calendar.startOfDay(for:data.challengeStart ?? data.start)
        let elapsed = max(0,calendar.dateComponents([.day],from:start,to:todayStart).day ?? 0)
        return (0..<7).map { index in
            guard let date = calendar.date(byAdding:.day,value:index-elapsed%7,to:todayStart),date <= todayStart else {return false}
            return data.log[dayKey(date)]?.done.count == 3
        }
    }
}

struct WeekInvite:View {
    @EnvironmentObject var store:Store
    let profile:Profile
    var tracking = false
    @State private var image:Image?
    var days:[Bool] {tracking ? store.resetWeek:Array(repeating:false,count:7)}
    // In the app the screen already has a landscape. Add the second illustration
    // only to the exported invitation so the same scene never appears twice.
    func card(export:Bool) -> some View {
        VStack(spacing:10) {
            if export {
                VStack(spacing:0) {
                    Mark(size:23).padding(.top,20)
                    LandscapeArt(scene:.bloom,animated:false)
                        .overlay(alignment:.bottom) {
                            Text("7-day challenge").font(.display(28)).tracking(-0.7).padding(.bottom,16)
                        }
                }.background(Landscape.bloom.sky)
            } else {
                Text("7-DAY CHALLENGE").small(11).tracking(1.4).foregroundStyle(Color.violet).padding(.top,16)
            }
            Text(profile.goal.rawValue).headline(31).padding(.horizontal,12)
            HStack(spacing:6) {
                ForEach(0..<7){i in
                    Group {
                        if days[i] { Image(systemName:"checkmark").font(.system(size:13,weight:.bold)) }
                        else { Text("\(i+1)").small(14) }
                    }.frame(width:30,height:30)
                        .foregroundStyle(days[i] ? Color.black:.violet)
                        .background(days[i] ? Color.leaf:.violet.opacity(0.17),in:Circle())
                }
            }.accessibilityHidden(true)
            Text("\(profile.minutes) min a day  ·  \(days.filter{$0}.count)/7 days complete").small().foregroundStyle(Color.ash)
            Text("Do a week with me?").font(.label(16,.bold)).foregroundStyle(Color.violet).padding(.bottom,16)
        }.frame(maxWidth:.infinity).foregroundStyle(Color.white).background(Color.panel)
            .clipShape(RoundedRectangle(cornerRadius:24))
    }
    var body:some View {
        VStack(spacing:10) {
            card(export:false)
            Text("Finish all three sessions to light up a day. A new challenge starts every seven days.").font(.label(13)).foregroundStyle(Color.ash)
            if let image {
                ShareLink(item:image,preview:SharePreview("My Reset week",image:image)){
                    Label("Challenge a friend",systemImage:"square.and.arrow.up").small(15).frame(minHeight:44).foregroundStyle(Color.blueInk)
                }
            }
        }.multilineTextAlignment(.center).task(id:days) {
            let renderer = ImageRenderer(content:card(export:true).frame(width:328).padding(16).background(Color.night).environment(\.colorScheme,.dark))
            renderer.scale = 3
            if let output = renderer.uiImage {image = Image(uiImage:output)}
        }
    }
}
