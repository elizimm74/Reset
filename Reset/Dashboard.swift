import SwiftUI

struct Home: View {
    @EnvironmentObject var store: Store
    @State private var showAlarm = false
    @State private var pendingOnly = false
    @State private var scoreDetails = false
    @State private var extras = false
    @State var tab = 0
    @State var focus = 0
    @State var editing = ProcessInfo.processInfo.arguments.contains("-showResetSetup")
    var p:Profile {store.profile}
    var body:some View {
        TabView(selection:$tab) {
            today.tabItem {Label("Today",systemImage:"sun.max.fill")}.tag(0)
            Planner(editing:$editing).tabItem {Label("Plan",systemImage:"calendar")}.tag(1)
            SessionView(selection:$focus).tabItem {Label("Focus",systemImage:"timer")}.tag(2)
            Journal().tabItem {Label("Journal",systemImage:"book.closed.fill")}.tag(3)
            History().tabItem {Label("Progress",systemImage:"chart.bar.fill")}.tag(4)
        }.multilineTextAlignment(.center).foregroundStyle(Color.ink).tint(.white)
        .timerDock(tab != 2 && store.data.session != nil) {
            if let session = store.data.session {
                TimerStrip(session:session,title:p.titles[session.slot]) {
                    focus = session.slot
                    tab = 2
                }
            }
        }
        .onOpenURL { url in
            guard url.scheme == "resettimer", url.host == "focus" else {return}
            focus = store.data.session?.slot ?? focus
            tab = 2
        }
        .task(id:store.data.session?.started) {
            guard let session = store.data.session, session.started != nil else {return}
            do {try await Task.sleep(for:.seconds(session.left(Date()) + 0.1))}
            catch {return}
            store.syncLiveTimer()
        }
        .sensoryFeedback(.selection,trigger:tab)
        .buttonStyle(Press())
        .onAppear { focus = store.data.session?.slot ?? p.order.first(where:{!store.done.contains($0)}) ?? 0 }
        .fullScreenCover(isPresented:$editing) { Setup(editing:true) }
        .alert("Reset",isPresented:Binding(get:{store.notice != nil},set:{ if !$0 {store.notice = nil} })) {
            Button("OK") { store.notice = nil }
        } message: { Text(store.notice ?? "") }
    }
    var today:some View {
        let next = store.data.session?.slot ?? p.order.first(where:{!store.done.contains($0)})
        let scene = Landscape.dusk
        let score = store.done.reduce(0){$0+p.shares[$1]}
        return ScrollView(showsIndicators:false) {
            VStack(spacing:14) {
                LandscapeArt(scene:scene,framing:.panorama,artwork:"BatterySky")
                    .overlay(alignment:.top) {
                        HStack(spacing:6) {
                            Mark(size:23)
                            Spacer()
                            Button {tab = 4} label:{
                                Label("\(store.streak)",systemImage:"flame").small(15).frame(minWidth:44,minHeight:44)
                            }.accessibilityLabel("\(store.streak) day streak, view progress")
                            Button {showAlarm = true} label:{
                                Image(systemName:p.wakeAlarm == true ? "alarm.fill":"alarm").frame(width:44,height:44)
                            }.accessibilityLabel("Edit alarm and sounds").sheet(isPresented:$showAlarm){AlarmSettings(profile:p)}
                        }.padding(.leading,22).padding(.trailing,12)
                    }
                    .overlay {
                        Button {scoreDetails = true} label:{
                            DailyBattery(score:score)
                        }.accessibilityLabel("Daily reset, \(score) percent")
                        .accessibilityHint("How your daily score works")
                        .sheet(isPresented:$scoreDetails){ScoreBreakdown(profile:p,done:store.done)}
                        .offset(y:-8)
                    }
                    .overlay(alignment:.bottom) {
                        Text("DAY \(store.day)  ·  \(store.done.count) OF 3 COMPLETE")
                            .small(12).tracking(1.25).foregroundStyle(.white)
                            .padding(.bottom,10)
                    }.padding(.horizontal,-18)
                Button {
                    if let next {focus = next;tab = 2} else {tab = 3}
                } label:{
                    HStack(spacing:9) {
                        Image(systemName:next == nil ? "pencil" : store.data.session == nil ? "play.fill":"timer").font(.system(size:12,weight:.bold))
                        Text(next.map { slot in
                            store.data.session == nil ? ["Start moving","Start deep work","Start practice"][slot] + " · \(p.lengths[slot]) min" : "Return to timer"
                        } ?? "Day complete. Write a note")
                            .font(.label(15,.bold)).lineLimit(1).minimumScaleFactor(0.8)
                    }.padding(.horizontal,22).frame(minHeight:44).foregroundStyle(Color.night).background(.white,in:Capsule())
                }.accessibilityIdentifier("upNext")
                HStack {
                    Text(store.today.formatted(.dateTime.weekday(.wide).month(.abbreviated).day())).font(.display(20))
                    Spacer()
                    Button(pendingOnly ? "Show all":"Hide done"){pendingOnly.toggle()}.small(13).foregroundStyle(Color.ash).frame(minHeight:44)
                }.padding(.top,6)
                VStack(spacing:0) {
                    ForEach(p.order.filter{ !pendingOnly || !store.done.contains($0) },id:\.self){i in
                        sessionRow(i)
                    }
                    if pendingOnly && store.done.count == 3 {
                        Button("All done · Show all"){pendingOnly = false}.frame(minHeight:44)
                    }
                }
                HStack {
                    BlockerButton()
                    Spacer()
                    Button {extras = true} label:{
                        Label("Challenges",systemImage:"plus").small(14).frame(minHeight:44).padding(.horizontal,12)
                    }.accessibilityLabel("Challenges & extra tasks")
                }.foregroundStyle(Color.ash)
                .sheet(isPresented:$extras){
                    NavigationStack {
                        ScrollView {
                            VStack(spacing:20){
                                ChallengeDeck()
                                if !store.tasks(for:store.id).isEmpty {
                                    Text("Extra tasks").headline(24)
                                    TaskList(key:store.id,canEdit:false)
                                }
                            }.padding(18)
                        }.toolbar { Button("Done"){extras = false} }
                    }.presentationDetents([.medium,.large])
                }
            }.padding(.horizontal,18).padding(.bottom,18).buttonStyle(Press())
        }.resetScrollSurface().sensoryFeedback(.success,trigger:store.done.count){$1 > $0}
    }
    private func sessionRow(_ i:Int)->some View {
        let done = store.done.contains(i)
        let tint = done ? Color.ash:Color.ink
        return HStack(spacing:4) {
            Button {focus = i;tab = 2} label:{
                HStack(spacing:13) {
                    Image(systemName:["sunrise","scope","bolt"][i]).font(.system(size:18,weight:.medium))
                        .foregroundStyle(Color.ash).frame(width:27)
                    VStack(alignment:.leading,spacing:4) {
                        Text(p.titles[i]).font(.label(16,.semibold)).foregroundStyle(tint).strikethrough(done).lineLimit(2)
                        if let s = store.data.session, s.slot == i {
                            TimelineView(.periodic(from:.now,by:1)){tick in
                                Text(s.left(tick.date) == 0 ? "Time’s up" : "\(s.started == nil ? "Paused":"In progress") · \(duration(s.left(tick.date)))").small(13).foregroundStyle(tint)
                            }
                        } else {
                            Text("\(clock(p.times[i]))  ·  \(p.lengths[i]) min").font(.label(13)).foregroundStyle(Color.ash)
                        }
                    }.multilineTextAlignment(.leading)
                    Spacer(minLength:0)
                    Text("\(p.shares[i])%").font(.label(13)).foregroundStyle(Color.ash)
                }.frame(minHeight:64).contentShape(Rectangle())
            }.accessibilityIdentifier("session\(i)")
            Button {withAnimation(.snappy){store.toggle(i)}} label:{
                Image(systemName:done ? "checkmark.circle.fill":"circle")
                    .contentTransition(.symbolEffect(.replace)).symbolEffect(.bounce,value:done)
                    .font(.system(size:21)).foregroundStyle(done ? Color.ink:Color.ash.opacity(0.55)).frame(width:44,height:56)
            }.accessibilityLabel(done ? "Undo \(labels[i])":"Complete \(labels[i])")
        }.padding(.vertical,2)
    }
}

struct ScoreBreakdown:View {
    let profile:Profile
    let done:Set<Int>
    @Environment(\.dismiss) private var dismiss
    var body:some View {
        ScrollView {
            VStack(spacing:18) {
                Text("Your daily 100%").font(.display(28))
                Text("Your \(profile.minutes) planned minutes set the weight of each session. Check it off to earn its full share. Your score resets at midnight.").foregroundStyle(Color.ash)
                ForEach(profile.order,id:\.self){ i in
                    HStack {
                        Image(systemName:done.contains(i) ? "checkmark.circle.fill":icons[i]).foregroundStyle(hues[i]).frame(width:30)
                        Text(profile.titles[i]).multilineTextAlignment(.leading)
                        Spacer()
                        Text("\(profile.lengths[i]) min").foregroundStyle(Color.ash)
                        Text("\(profile.shares[i])%").small(16).foregroundStyle(hues[i])
                    }
                }
                Action(title:"Done",icon:""){dismiss()}
            }.multilineTextAlignment(.center).padding(24).padding(.top,16)
        }.presentationDetents([.medium,.large]).presentationDragIndicator(.visible)
    }

}

struct TaskList: View {
    @EnvironmentObject var store:Store
    var key:String
    var canEdit:Bool
    var body:some View {
        ForEach(store.tasks(for:key)) { task in
            HStack {
                Button {
                    var list = store.tasks(for:key)
                    if let i = list.firstIndex(where:{$0.id==task.id}) { list[i].done.toggle(); store.updateTasks(list,for:key) }
                } label: {
                    HStack {
                        Image(systemName:task.done ? "checkmark.circle.fill":"circle").font(.title2).foregroundStyle(Color.leaf)
                        Text(task.title).strikethrough(task.done).multilineTextAlignment(.leading)
                        Spacer(minLength:0)

                    }.contentShape(Rectangle())
                }.accessibilityLabel(task.title).accessibilityValue(task.done ? "Done":"Open")
                if canEdit {
                    Button {
                        store.updateTasks(store.tasks(for:key).filter{$0.id != task.id},for:key)
                    } label:{Image(systemName:"trash").foregroundStyle(.red).frame(width:40,height:44)}.accessibilityLabel("Delete "+task.title)
                }
            }.frame(minHeight:44)
        }
    }
}

struct Planner: View {
    @EnvironmentObject var store:Store
    @Binding var editing:Bool
    @State var adjusting = false
    @State private var alarms = false
    @State var text = ""
    @State private var taskDay = 0
    var key:String {taskDay == 1 ? dayKey(Calendar.current.date(byAdding:.day,value:1,to:store.today)!) : store.id}
    func add() {
        guard !text.clean.isEmpty else {return}
        store.updateTasks(store.tasks(for:key)+[Extra(title:text.clean)],for:key)
        text = ""
    }
    var body:some View {
        VStack(spacing:0) {
            ScrollView(showsIndicators:false) {
                VStack(spacing:18) {
                Button {adjusting = true} label:{
                    MountainHeader(scene:.forest,caption:"\(store.profile.minutes) min daily",title:"My plan",action:"pencil")
                }.buttonStyle(.plain).padding(.horizontal,-18).accessibilityLabel("Edit routine")
                Button { alarms = true } label:{
                    HStack(spacing:10) {
                        Image(systemName:"alarm.fill").foregroundStyle(Landscape.dawn.accent)
                        Text("Alarm & sounds").font(.label(15,.bold))
                        Spacer(minLength:0)
                        Text(store.soundName(for:store.profile)).font(.label(14,.medium)).lineLimit(1)
                            .foregroundStyle(Color.ash).layoutPriority(-1)
                        Image(systemName:"chevron.right").font(.system(size:13,weight:.semibold))
                    }.tile()
                }.accessibilityLabel("Alarm & sounds").accessibilityValue(store.soundName(for:store.profile))
                PlanList(p:store.profile)
                DisclosureGroup("Practice exercises"){Week(p:store.profile).padding(.top,12)}.font(.label(16,.medium))
                Text("Extra tasks").font(.display(20)).frame(maxWidth:.infinity,alignment:.leading).padding(.top,4)
                SceneSelector(label:"Day",options:["Today","Tomorrow"],scene:.forest,selection:$taskDay)
                HStack {
                    TextField("Add a task",text:$text).submitLabel(.done).onSubmit(add)
                    Button(action:add) { Image(systemName:"plus.circle.fill").font(.title).foregroundStyle(text.clean.isEmpty ? Color.ash:Color.leaf).frame(width:44,height:44) }.accessibilityLabel("Add task").disabled(text.clean.isEmpty)
                }.tile()
                TaskList(key:key,canEdit:true)
                DisclosureGroup("Preferences") {
                Toggle("Daily reminders",isOn:Binding(get:{store.data.reminders},set:{store.remind($0)})).tile()
                Text("Get an alert at each start time and when a timer ends.").font(.label(14)).foregroundStyle(Color.ash)
                Button("Revisit onboarding") {
                    var p = store.profile
                    p.wantsAlerts = store.data.reminders
                    store.data.draft = p
                    store.data.page = 0
                    editing = true
                }.frame(maxWidth:.infinity,minHeight:46).foregroundStyle(Color.leaf)
                }
                }.padding(.horizontal,18).padding(.bottom,18)
            }.resetScrollSurface().scrollDismissesKeyboard(.interactively)
        }
            .sheet(isPresented:$adjusting){QuickEdit(p:store.profile)}
            .sheet(isPresented:$alarms){AlarmSettings(profile:store.profile)}
    }
}
struct QuickEdit:View {
    @EnvironmentObject var store:Store
    @Environment(\.dismiss) var dismiss
    @State var p:Profile
    var body:some View {
        NavigationStack {
            ScrollView {
                VStack(spacing:15) {
                    MountainHeader(scene:.forest,caption:"My plan",title:"Edit routine",framing:.compact).padding(.horizontal,-20)
                    Picker("Priority",selection:$p.goal) { ForEach(Goal.allCases,id:\.self){Text($0.rawValue).tag($0)} }.tile()
                    Picker("Move",selection:$p.move) { ForEach(Move.allCases,id:\.self){Text($0.rawValue).tag($0)} }.tile()
                    TextField("Work project",text:$p.focus).tile()
                    TextField("Skill",text:$p.skill).tile()
                    DisclosureGroup("Alarm & sounds"){SoundPicker(profile:$p)}
                    Budget(p:$p)
                    Schedule(p:$p)
                    Text("Changing an activity or duration clears its checkmark for today and stops the timer. Previous days stay in your history.").font(.label(13)).foregroundStyle(Color.ash)
                }.multilineTextAlignment(.center).padding(.horizontal,20).padding(.bottom,20)
            }.resetScrollSurface().environment(\.landscapeScene,.forest).navigationBarTitleDisplayMode(.inline)
                .toolbarBackground(Landscape.forest.sky,for:.navigationBar)
                .toolbarBackground(.visible,for:.navigationBar)
                .toolbar {
                    ToolbarItem(placement:.cancellationAction) {Button("Cancel",systemImage:"xmark"){dismiss()}.labelStyle(.iconOnly)}
                    ToolbarItem(placement:.confirmationAction) {Button("Save",systemImage:"checkmark"){store.commit(p);dismiss()}.labelStyle(.iconOnly).disabled(!p.valid || p.focus.clean.isEmpty || p.skill.clean.isEmpty)}
                }
        }
    }
}
struct Journal:View {
    @EnvironmentObject var store:Store
    @State var selected = Date()
    @State private var query = ""
    @State private var archive = false
    @State private var showDates = false
    private enum Field { case title,body }
    @FocusState private var field:Field?
    var key:String {dayKey(selected)}
    var entry:Entry {store.entry(for:key)}
    let moods = ["Very low","Low","Okay","Good","Great"]
    var body:some View {
        ScrollView(showsIndicators:false) {
            VStack(spacing:15) {
                VStack(spacing:5) {
                    if field == nil {
                    MountainHeader(scene:.forMood(entry.mood),caption:selected.formatted(.dateTime.weekday(.wide)),title:"My notebook",framing:.compact).padding(.horizontal,-18)
                    }
                    HStack {
                        Button {turn(-1)} label:{Image(systemName:"chevron.left").frame(width:44,height:44)}.accessibilityLabel("Previous day")
                    Button { field = nil; showDates = true } label: {
                        Label(selected.formatted(date:.abbreviated,time:.omitted),systemImage:"calendar")
                            .font(.label(15,.bold)).foregroundStyle(Landscape.forMood(entry.mood).accent)
                            .frame(minHeight:44).padding(.horizontal,16).resetGlass(30)
                    }.accessibilityLabel("Journal date")
                        .accessibilityValue(selected.formatted(date:.long,time:.omitted))
                        .sheet(isPresented:$showDates) {
                            ScrollView {
                                VStack(spacing:12) {
                                    Text("Journal date").font(.display(24))
                                    DatePicker("Journal date",selection:$selected,in:...Date(),displayedComponents:.date)
                                        .datePickerStyle(.graphical).labelsHidden()
                                        .tint(Landscape.forMood(entry.mood).accent)
                                    Action(title:"Done",icon:"checkmark") { showDates = false }
                                }.padding(20)
                            }.presentationDetents([.height(520),.large]).presentationBackground(Color.night)
                        }
                        Button {turn(1)} label:{Image(systemName:"chevron.right").frame(width:44,height:44)}.accessibilityLabel("Next day").disabled(Calendar.current.isDateInToday(selected))
                        Spacer()
                        Button {field = nil;archive = true} label:{Image(systemName:"books.vertical").frame(width:44,height:44)}.accessibilityLabel("All entries")
                    }
                }

                if field == nil {
                HStack {
                    ForEach(0..<5) {i in
                        Button {
                            var next = entry
                            next.mood = next.mood == i ? nil:i
                            withAnimation(.bouncy){store.save(next,for:key)}
                        } label:{
                            let color = Landscape.forMood(i).accent
                            Image(systemName:["cloud.heavyrain","cloud.rain","cloud","cloud.sun","sun.max"][i]).font(.system(size:23,weight:.medium)).foregroundStyle(entry.mood == i ? Color.night:color).frame(maxWidth:.infinity,minHeight:44).background(entry.mood == i ? color:Color.clear,in:RoundedRectangle(cornerRadius:16))
                        }.accessibilityLabel(moods[i]).accessibilityAddTraits(entry.mood == i ? .isSelected:[])
                    }
                }
                if let mood = entry.mood {Text(moods[mood]).id(mood).transition(.scale.combined(with:.opacity)).foregroundStyle(Landscape.forMood(mood).accent).small(15)}
                }
                VStack(alignment:.leading,spacing:14) {
                    HStack {
                    TextField("Untitled",text:Binding(get:{entry.title ?? ""},set:{value in
                        var next = entry; next.title = value; store.save(next,for:key)
                    })).font(.display(25)).focused($field,equals:.title)
                    Menu {
                        ForEach(["What went well?","What do I want to remember?","What got in the way?","What will I try tomorrow?","What am I grateful for?","Free write"],id:\.self) { prompt in
                            Button(prompt) {var next = entry; next.prompt = prompt; store.save(next,for:key)}
                        }
                    } label:{Image(systemName:"lightbulb").frame(width:44,height:44).foregroundStyle(Landscape.forMood(entry.mood).accent)}
                    .accessibilityLabel("Choose writing prompt")
                    }
                    if let prompt = entry.prompt, prompt != "Free write" {
                        Text(prompt).font(.label(15,.semibold)).foregroundStyle(Landscape.forMood(entry.mood).accent)
                    }
                    TextField(entry.prompt != nil ? "Start writing…" : store.data.log[key]?.profile.checkIn ?? store.profile.checkIn ?? "What went well?",text:Binding(get:{entry.text},set:{value in
                        var next = entry; next.text = value; store.save(next,for:key)
                    }),axis:.vertical).lineLimit(8...).font(.label(17)).lineSpacing(9)
                    .frame(maxWidth:.infinity,minHeight:225,alignment:.topLeading)
                    .contentShape(Rectangle())
                    .onTapGesture {field = .body}
                    .background {
                        if entry.text.isEmpty {
                            Canvas { context,size in
                                for y in stride(from:CGFloat(30),to:size.height,by:30) {
                                    context.fill(Path(CGRect(x:0,y:y,width:size.width,height:1)),with:.color(.white.opacity(0.09)))
                                }
                            }.allowsHitTesting(false)
                        }
                    }.accessibilityIdentifier("reflection").focused($field,equals:.body)
                    HStack {
                        Text("\(entry.text.split(whereSeparator:\.isWhitespace).count) words")
                        Spacer()
                        if store.data.entries?[key] != nil {Text("Saved")}
                    }.small(12).foregroundStyle(Color.ash)
                }.multilineTextAlignment(.leading).padding(20).background(Color.panel,in:RoundedRectangle(cornerRadius:20))
            }.padding(.horizontal,18).padding(.bottom,18)
        }.resetScrollSurface().scrollDismissesKeyboard(.interactively)
            .toolbar { ToolbarItemGroup(placement:.keyboard){Spacer();Button("Done",systemImage:"checkmark"){field = nil}.labelStyle(.iconOnly)} }
            .sheet(isPresented:$archive) { library }
    }
    func turn(_ delta:Int) {
        field = nil
        selected = Calendar.current.date(byAdding:.day,value:delta,to:selected) ?? selected
    }
    var library:some View {
        NavigationStack {
            let entries = store.data.entries ?? [:]
            let keys = entries.keys.sorted(by:>).filter { k in
                let note = store.entry(for:k)
                return query.isEmpty || [k,note.title ?? "",note.text].joined(separator:" ").localizedCaseInsensitiveContains(query)
            }
            List {
                if keys.isEmpty {Text("No entries found")}
                ForEach(keys,id:\.self) { k in
                    let e = store.entry(for:k)
                    Button {
                        let numbers = k.split(separator:"-").compactMap{Int($0)}
                        if numbers.count==3, let day = Calendar.current.date(from:DateComponents(year:numbers[0],month:numbers[1],day:numbers[2])) {selected = day; field = nil;archive = false}
                    } label:{
                        HStack {
                            Text(e.mood.map{moods[$0]} ?? "Note").small().foregroundStyle(Color.leaf)
                            VStack() {
                                Text(k).small().foregroundStyle(Color.ash)
                                Text((e.title ?? "").clean.isEmpty ? (e.text.isEmpty ? "Mood check-in":e.text) : (e.title ?? "")).lineLimit(1)
                            }

                            Image(systemName:"chevron.right")
                        }.padding(.vertical,8).tile()
                    }
                }
            }.navigationTitle("All entries").searchable(text:$query,prompt:"Search notes")
                .toolbar {Button("Done"){archive = false}}
        }
    }
}

private struct TimerStrip:View {
    @EnvironmentObject var store:Store
    let session:Session
    let title:String
    let open:()->Void
    var body:some View {
        TimelineView(.periodic(from:.now,by:1)) { tick in
            let left = session.left(tick.date)
            let paused = session.started == nil
            HStack(spacing:8) {
                Button(action:open) {
                    HStack {
                        Image(systemName:"timer").foregroundStyle(Color.leaf)
                        Text(title).lineLimit(1)
                        Spacer()
                        Text(left == 0 ? "Time’s up" : duration(left)).monospacedDigit()
                    }.frame(minHeight:44).contentShape(Rectangle())
                }.accessibilityIdentifier("openTimer")
                if left > 0 {
                    Button { store.timer(session.slot) } label:{
                        Image(systemName:paused ? "play.fill":"pause.fill").frame(width:44,height:44)
                    }.accessibilityLabel(paused ? "Resume timer":"Pause timer")
                }
            }.font(.label(15,.bold)).padding(.leading,18).padding(.trailing,6).buttonStyle(.plain)
        }
    }
}

private struct DailyBattery: View {
    let score: Int
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var blinking = false
    @State private var raised = false
    @State private var cheering = false

    private let ink = Color(rgb:0x201c33)
    private let shell = RoundedRectangle(cornerRadius:29,style:.continuous)
    private let window = RoundedRectangle(cornerRadius:22,style:.continuous)

    var body: some View {
        ZStack {
            ForEach([-1,1],id:\.self) { side in
                let sign = CGFloat(side)
                Image(systemName:"sparkle")
                    .font(.system(size:side < 0 ? 16:20))
                    .foregroundStyle(.white)
                    .scaleEffect(cheering ? 1.4 : raised ? 1:0.78)
                    .offset(x:sign*132,y:sign * -22)
                Circle().fill(.white).frame(width:4,height:4)
                    .offset(x:sign*119,y:sign * -38)
                Capsule().fill(ink).frame(width:20,height:25)
                    .overlay(Capsule().fill(Color(rgb:0xe9e6fc)).padding(3))
                    .rotationEffect(.degrees(sign * (cheering ? -34:12)))
                    .offset(x:sign*51,y:raised ? 51:48)
            }
            RoundedRectangle(cornerRadius:9).fill(Color(rgb:0xd0cbe6))
                .frame(width:21,height:42)
                .overlay(RoundedRectangle(cornerRadius:9).stroke(ink,lineWidth:3))
                .offset(x:104)
            shell.fill(ink).frame(width:211,height:101).offset(y:4)
            shell.fill(Color(rgb:0xc5bedf)).frame(width:205,height:96).offset(y:3)
            shell.fill(.white).frame(width:205,height:94)
            ZStack(alignment:.leading) {
                Color(rgb:0xe6e3f4)
                Color(rgb:0x95e8c7)
                    .frame(width:191 * CGFloat(score) / 100)
                    .animation(still ? nil:.smooth(duration:0.6),value:score)
            }.frame(width:191,height:80).clipShape(window)
            .overlay(window.stroke(ink.opacity(0.14),lineWidth:1.5))
            .overlay(alignment:.topLeading) {
                HStack(spacing:4) {
                    Capsule().frame(width:25,height:4)
                    Circle().frame(width:4,height:4)
                }.foregroundStyle(.white.opacity(0.85)).offset(x:16,y:7)
            }
            face.offset(x:-55)
            Text("\(score)%").font(.display(42)).tracking(-1.7)
                .foregroundStyle(ink).lineLimit(1).minimumScaleFactor(0.55)
                .frame(width:104).offset(x:33)
                .contentTransition(.numericText())
                .animation(still ? nil:.snappy,value:score)
        }
        .frame(width:284,height:124)
        .offset(x:-4)
        .scaleEffect(cheering ? 1.05:1)
        .rotationEffect(.degrees(cheering ? -4:0))
        .offset(y:cheering ? -7 : raised ? -3:2)
        .task(id:still) {
            raised = false
            blinking = false
            guard !still else {return}
            withAnimation(.easeInOut(duration:1.6).repeatForever()) {raised = true}
            do {
                while !Task.isCancelled {
                    try await Task.sleep(for:.seconds(3.7))
                    withAnimation(.linear(duration:0.07)) {blinking = true}
                    try await Task.sleep(for:.milliseconds(150))
                    withAnimation(.linear(duration:0.08)) {blinking = false}
                }
            } catch {blinking = false}
        }
        .task(id:score) {
            guard !still, score > 0 else {cheering = false;return}
            withAnimation(.spring(duration:0.2)) {cheering = true}
            do {try await Task.sleep(for:.milliseconds(240))} catch {return}
            withAnimation(.spring(duration:0.38,bounce:0.45)) {cheering = false}
        }
    }

    private var face: some View {
        ZStack {
            ForEach([-1,1],id:\.self) { side in
                let sign = CGFloat(side)
                Group {
                    if score == 100 {
                        Path { path in
                            path.move(to:CGPoint(x:0,y:7))
                            path.addQuadCurve(to:CGPoint(x:11,y:7),control:CGPoint(x:5.5,y:-6))
                        }.stroke(ink,style:StrokeStyle(lineWidth:4,lineCap:.round))
                    } else {
                        Capsule().fill(ink)
                            .overlay(alignment:.topLeading) {
                                Circle().fill(.white).frame(width:3,height:3).padding(2)
                            }.scaleEffect(y:blinking ? 0.13:1)
                    }
                }.frame(width:10,height:16).offset(x:sign*17,y:-3)
                Ellipse().fill(Color(rgb:0xff9eac)).frame(width:12,height:6)
                    .offset(x:sign*23,y:9)
            }
            Path { mouth in
                mouth.move(to:CGPoint(x:0,y:0))
                mouth.addQuadCurve(to:CGPoint(x:15,y:0),control:CGPoint(x:7.5,y:score == 100 ? 16:10))
            }.stroke(ink,style:StrokeStyle(lineWidth:3.2,lineCap:.round))
                .frame(width:15,height:9).offset(y:9)
        }
    }
}
