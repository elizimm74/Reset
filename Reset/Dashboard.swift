import SwiftUI

struct Home: View {
    @EnvironmentObject var store: Store
    @State private var extras = false
    @Namespace private var glass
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
        }.multilineTextAlignment(.center).foregroundStyle(Color.ink).tint(.violet)
        .foldingTabs()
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
        .fullScreenCover(isPresented:$editing) { Setup(editing:true).preferredColorScheme(.light) }
        .alert("Reset",isPresented:Binding(get:{store.notice != nil},set:{ if !$0 {store.notice = nil} })) {
            Button("OK") { store.notice = nil }
        } message: { Text(store.notice ?? "") }
    }
    /// Tor, one number, one next step. Everything else on Today feeds that number.
    var today:some View {
        let next = store.data.session?.slot ?? p.order.first(where:{!store.done.contains($0)})
        let scene = Landscape.forSession(next)
        return ScrollView(showsIndicators:false) {
            VStack(spacing:18) {
                LandscapeArt(scene:scene,tor:Double(store.charge)).padding(.horizontal,-18)
                VStack(spacing:4) {
                    Text(store.streak > 1 ? "Day \(store.day), \(store.streak)-day streak":"Day \(store.day)")
                        .small(14).foregroundStyle(scene.accent)
                    ChargeMeter(level:store.charge)
                }.padding(.horizontal,14)
                if let next {
                    Action(title:nextTitle(next),icon:"play.fill") {focus = next;tab = 2}
                        .accessibilityIdentifier("upNext")
                } else {
                    Action(title:"Day complete. Write it down",icon:"pencil") {tab = 3}
                        .accessibilityIdentifier("upNext")
                }
                VStack(spacing:0) {
                    ForEach(p.order,id:\.self) { i in sessionRow(i) }
                    ForEach(p.dailyChores,id:\.self) { chore in
                        CheckRow(title:chore,detail:"+\(Charge.worth(Charge.chore,start:p.startingCharge))%",icon:"house",color:.leaf,
                                 done:store.choresDone.contains(chore),checkLabel:chore) {store.toggleChore(chore)}
                    }
                }.padding(.vertical,6).background(Color.panel,in:RoundedRectangle(cornerRadius:24))
                Button {extras = true} label:{
                    Text("Challenges & extra tasks").small(15).glassTile()
                }.morphSource("extras",in:glass)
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
                        }.multilineTextAlignment(.center).toolbar { Button("Done"){extras = false} }
                    }.presentationDetents([.medium,.large]).morphSheet("extras",in:glass)
                }
            }.padding(.horizontal,18).padding(.bottom,18).buttonStyle(Press())
        }.landscapeTop(scene).sensoryFeedback(.success,trigger:store.charge){$1 > $0}
    }
    private func nextTitle(_ slot:Int) -> String {
        guard let session = store.data.session else {return p.titles[slot]}
        return session.left(Date()) == 0 ? "Time’s up. Check it off":session.started == nil ? "Resume your session":"Back to your session"
    }
    private func sessionRow(_ i:Int) -> some View {
        let done = store.done.contains(i)
        let session = store.data.session?.slot == i ? store.data.session:nil
        return TimelineView(.periodic(from:.now,by:session?.started == nil ? 60:1)) { c in
            CheckRow(title:p.titles[i],
                     detail:session.map{ $0.left(c.date) == 0 ? "Time’s up":"\($0.started == nil ? "Paused":"In progress"), \(duration($0.left(c.date)))" }
                        ?? "\(clock(p.times[i])), \(p.lengths[i]) min",
                     icon:icons[i],color:hues[i],done:done,checkLabel:labels[i],openID:"session\(i)",
                     open:{focus = i;tab = 2}) {store.toggle(i)}
        }
    }
}

/// One centered row: symbol, name, checkbox. The two outer columns match, so the name sits in the middle.
struct CheckRow:View {
    let title:String
    let detail:String
    let icon:String
    let color:Color
    let done:Bool
    let checkLabel:String
    var openID = ""
    var open:(()->Void)? = nil
    let toggle:()->Void

    private var words:some View {
        VStack(spacing:3) {
            Text(title).font(.label(16,.bold)).strikethrough(done).fixedSize(horizontal:false,vertical:true)
            Text(done ? "Done":detail).font(.label(14)).foregroundStyle(done ? Color.leaf:Color.ash).monospacedDigit()
        }.multilineTextAlignment(.center).frame(maxWidth:.infinity,minHeight:58).contentShape(Rectangle())
    }
    var body:some View {
        HStack(spacing:4) {
            Image(systemName:icon).icon(17,.semibold).foregroundStyle(done ? Color.leaf:color).frame(width:44).accessibilityHidden(true)
            if let open {
                Button(action:open) {words}.accessibilityIdentifier(openID)
            } else {
                // The checkbox already speaks for the whole row.
                words.accessibilityHidden(true).onTapGesture {withAnimation{toggle()}}
            }
            Button {withAnimation{toggle()}} label:{
                Image(systemName:done ? "checkmark.square.fill":"square").contentTransition(.symbolEffect(.replace)).symbolEffect(.bounce,value:done)
                    .icon(24).foregroundStyle(done ? Color.leaf:Color.ash).frame(width:44,height:54).contentShape(Rectangle())
            }.accessibilityLabel(done ? "Undo \(checkLabel)":"Complete \(checkLabel)")
        }.padding(.horizontal,8)
    }
}

struct TaskList: View {
    @EnvironmentObject var store:Store
    var key:String
    var canEdit:Bool
    var body:some View {
        ForEach(store.tasks(for:key)) { task in
            HStack(spacing:0) {
                Button {
                    var list = store.tasks(for:key)
                    if let i = list.firstIndex(where:{$0.id==task.id}) { list[i].done.toggle(); store.updateTasks(list,for:key) }
                } label: {
                    HStack(spacing:0) {
                        Image(systemName:task.done ? "checkmark.square.fill":"square").font(.title2).foregroundStyle(Color.leaf).frame(width:44)
                        Text(task.title).strikethrough(task.done).multilineTextAlignment(.center).frame(maxWidth:.infinity)
                    }.frame(minHeight:44).contentShape(Rectangle())
                }.accessibilityLabel(task.title).accessibilityValue(task.done ? "Done":"Open")
                if canEdit {
                    Button {
                        store.updateTasks(store.tasks(for:key).filter{$0.id != task.id},for:key)
                    } label:{Image(systemName:"trash").foregroundStyle(Color.coral).frame(width:44,height:44).contentShape(Rectangle())}.accessibilityLabel("Delete "+task.title)
                } else {
                    Color.clear.frame(width:44,height:1)
                }
            }.background(Color.panel,in:RoundedRectangle(cornerRadius:24))
        }
    }
}

struct Planner: View {
    @EnvironmentObject var store:Store
    @Binding var editing:Bool
    @State var adjusting = false
    @State private var alarms = false
    @Namespace private var glass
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
                MountainHeader(scene:.forest,caption:"\(store.profile.minutes) min a day",title:"My plan",framing:.compact).padding(.horizontal,-18)
                PlanList(p:store.profile)
                Action(title:"Edit routine",icon:"pencil") {adjusting = true}.morphSource("routine",in:glass)
                Button { alarms = true } label:{
                    VStack(spacing:3) {
                        Text("Alarm & sounds").font(.label(16,.bold))
                        Text(store.soundName(for:store.profile)).font(.label(14)).foregroundStyle(Color.ash).lineLimit(1)
                    }.padding(.vertical,8).glassTile()
                }.morphSource("alarm",in:glass).accessibilityLabel("Alarm & sounds").accessibilityValue(store.soundName(for:store.profile))
                Text("Extra tasks").headline(24).padding(.top,14)
                SceneSelector(label:"Day",options:["Today","Tomorrow"],scene:.forest,selection:$taskDay)
                HStack(spacing:0) {
                    Color.clear.frame(width:44,height:1)
                    TextField("Add a task",text:$text).submitLabel(.done).onSubmit(add).multilineTextAlignment(.center)
                    Button(action:add) { Image(systemName:"plus.square.fill").font(.title).foregroundStyle(text.clean.isEmpty ? Color.ash:Color.leaf).frame(width:44,height:44) }.accessibilityLabel("Add task").disabled(text.clean.isEmpty)
                }.background(Color.panel,in:RoundedRectangle(cornerRadius:24))
                TaskList(key:key,canEdit:true)
                DisclosureGroup("Practice exercises"){Week(p:store.profile).padding(.top,12)}.font(.label(16,.medium)).padding(.top,14)
                DisclosureGroup("Preferences") {
                    VStack(spacing:10) {
                        Toggle("Daily reminders",isOn:Binding(get:{store.data.reminders},set:{store.remind($0)})).tint(.leaf).tile()
                        Text("Get an alert at each start time and when a timer ends.").font(.label(14)).foregroundStyle(Color.ash)
                        Button("Revisit onboarding") {
                            var p = store.profile
                            p.wantsAlerts = store.data.reminders
                            store.data.draft = p
                            store.data.page = 0
                            editing = true
                        }.foregroundStyle(Color.leaf).glassTile()
                    }.padding(.top,10)
                }
                }.multilineTextAlignment(.center).padding(.horizontal,18).padding(.bottom,18)
            }.landscapeTop(.forest).scrollDismissesKeyboard(.interactively)
        }
            .sheet(isPresented:$adjusting){QuickEdit(p:store.profile).morphSheet("routine",in:glass)}
            .sheet(isPresented:$alarms){AlarmSettings(profile:store.profile).morphSheet("alarm",in:glass)}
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
            }.landscapeTop(.forest).environment(\.landscapeScene,.forest).navigationBarTitleDisplayMode(.inline)
                .sceneBar(.forest)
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
    @Namespace private var glass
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
                    GlassGroup { ZStack {
                        Button {field = nil;archive = true} label:{Image(systemName:"books.vertical").frame(width:44,height:44).resetGlass(16)}.accessibilityLabel("All entries")
                            .frame(maxWidth:.infinity,alignment:.trailing)
                    HStack {
                        Button {turn(-1)} label:{Image(systemName:"chevron.left").frame(width:44,height:44).resetGlass(16)}.accessibilityLabel("Previous day")
                    Button { field = nil; showDates = true } label: {
                        Label(selected.formatted(date:.abbreviated,time:.omitted),systemImage:"calendar")
                            .font(.label(15,.bold)).foregroundStyle(Landscape.forMood(entry.mood).accent)
                            .frame(minHeight:44).padding(.horizontal,16).resetGlass()
                    }.morphSource("date",in:glass).accessibilityLabel("Journal date")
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
                            }.presentationDetents([.height(520),.large]).sheetSurface().morphSheet("date",in:glass)
                        }
                        Button {turn(1)} label:{Image(systemName:"chevron.right").frame(width:44,height:44).resetGlass(16)}.accessibilityLabel("Next day").disabled(Calendar.current.isDateInToday(selected))
                    }
                    } }
                }

                if field == nil {
                GlassGroup { HStack(spacing:8) {
                    ForEach(0..<5) {i in
                        Button {
                            var next = entry
                            next.mood = next.mood == i ? nil:i
                            withAnimation(.bouncy){store.save(next,for:key)}
                        } label:{
                            let color = Landscape.forMood(i).accent
                            Image(systemName:["cloud.heavyrain","cloud.rain","cloud","cloud.sun","sun.max"][i]).icon(23,.medium).foregroundStyle(entry.mood == i ? Color.white:color).frame(maxWidth:.infinity,minHeight:48).soft(entry.mood == i ? color:.panel,tint:entry.mood == i ? color:nil,radius:20)
                        }.accessibilityLabel(moods[i]).accessibilityAddTraits(entry.mood == i ? .isSelected:[])
                    }
                } }
                if let mood = entry.mood {Text(moods[mood]).id(mood).transition(.scale.combined(with:.opacity)).foregroundStyle(Landscape.forMood(mood).accent).small(15)}
                }
                VStack(spacing:14) {
                    HStack(spacing:0) {
                    Color.clear.frame(width:44,height:1)
                    TextField("Untitled",text:Binding(get:{entry.title ?? ""},set:{value in
                        var next = entry; next.title = value; store.save(next,for:key)
                    })).font(.display(25)).multilineTextAlignment(.center).focused($field,equals:.title)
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
                    }),axis:.vertical).lineLimit(8...).font(.label(17)).lineSpacing(9).multilineTextAlignment(.leading)
                    .background {
                        if entry.text.isEmpty {
                            Canvas { context,size in
                                for y in stride(from:CGFloat(30),to:size.height,by:30) {
                                    context.fill(Path(CGRect(x:0,y:y,width:size.width,height:1)),with:.color(Color.line))
                                }
                            }.allowsHitTesting(false)
                        }
                    }.accessibilityIdentifier("reflection").focused($field,equals:.body)
                    HStack {
                        Text("\(entry.text.split(whereSeparator:\.isWhitespace).count) words")
                        if store.data.entries?[key] != nil {Text("Saved").foregroundStyle(Color.leaf)}
                    }.small(12).foregroundStyle(Color.ash)
                }.padding(20).background(Color.panel,in:RoundedRectangle(cornerRadius:24))
            }.padding(.horizontal,18).padding(.bottom,18)
        }.landscapeTop(.forMood(entry.mood)).scrollDismissesKeyboard(.interactively)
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
                        VStack(spacing:4) {
                            Text((e.title ?? "").clean.isEmpty ? (e.text.isEmpty ? "Mood check-in":e.text) : (e.title ?? "")).font(.label(16,.bold)).lineLimit(1)
                            Text(e.mood.map{"\(k), \(moods[$0].lowercased())"} ?? k).font(.label(14)).foregroundStyle(Color.ash)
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

#Preview("Today") {
    let store = Store(defaults:UserDefaults(suiteName:"reset.previews")!)
    if store.data.active == nil {store.commit(Profile())}
    return Home().environmentObject(store).font(.label(16,.medium))
}
