import SwiftUI

struct Home: View {
    @EnvironmentObject var store: Store
    @State private var showAlarm = false
    @State private var pendingOnly = false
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
        let scene = Landscape.forSession(next)
        return ScrollView(showsIndicators:false) {
            VStack(spacing:16) {
                Button {
                    if let next {focus = next;tab = 2} else {tab = 3}
                } label:{
                    MountainHeader(scene:scene,caption:store.data.session.map{ $0.left(Date()) == 0 ? "Time’s up" : $0.started == nil ? "Paused" : "In progress" } ?? next.map{"Up next    /    \(p.lengths[$0]) min"} ?? "Day \(store.day)",
                                   title:next.map{p.titles[$0]} ?? "Day complete.",
                                   action:next == nil ? "pencil":"play.fill",framing:.standard)
                }.buttonStyle(.plain).padding(.horizontal,-18).accessibilityIdentifier("upNext")
                HStack(spacing:8) {
                    Button {tab = 4} label:{
                        HStack(spacing:12) {
                            ZStack {
                                Circle().stroke(Color.line,lineWidth:5)
                                Circle().trim(from:0,to:Double(store.done.count)/3)
                                    .stroke(scene.accent,style:StrokeStyle(lineWidth:5,lineCap:.round))
                                    .rotationEffect(.degrees(-90))
                                Text("\(store.done.count)/3").small(13)
                            }.frame(width:48,height:48)
                            VStack(alignment:.leading,spacing:3) {
                                Text("Day \(store.day)").small(16)
                                Text("\(store.done.reduce(0){$0+p.lengths[$1]}) / \(p.minutes) min").small(12).foregroundStyle(Color.ash)
                            }
                        }.frame(maxWidth:.infinity,minHeight:68).contentShape(Rectangle())
                    }.accessibilityHint("View progress")
                    Button {tab = 3} label:{
                        VStack(spacing:6) {
                            Image(systemName:"book.pages.fill").foregroundStyle(Color.violet)
                            Text(store.entry(for:store.id).text.isEmpty ? "Write":"Read").small(13)
                        }.frame(maxWidth:.infinity,minHeight:68).contentShape(Rectangle())
                    }.frame(width:84)
                    Button {showAlarm = true} label:{
                        VStack(spacing:6) {
                            Image(systemName:"alarm.fill").foregroundStyle(Landscape.dawn.accent)
                            Text(clock(p.times[0])).small(12)
                        }.frame(maxWidth:.infinity,minHeight:68).contentShape(Rectangle())
                    }.frame(width:88).accessibilityHint("Edit alarm and sounds").sheet(isPresented:$showAlarm){AlarmSettings(profile:store.profile)}
                }.padding(.horizontal,6).resetGlass(26)
                HStack {
                    Text(store.today.formatted(.dateTime.month(.abbreviated).day())).font(.label(16,.bold))
                    Spacer()
                    BlockerButton()
                    Button(pendingOnly ? "Show all":"Hide done"){pendingOnly.toggle()}.small(14).foregroundStyle(scene.accent).frame(minHeight:44)
                }
                VStack(spacing:0) {
                ForEach(p.order.filter{ !pendingOnly || !store.done.contains($0) },id:\.self){i in
                    let done = store.done.contains(i)
                    let running = store.data.session?.slot == i
                    HStack(spacing:4) {
                        Badge(icon:icons[i],color:done ? .leaf:hues[i],side:36).frame(width:44)
                        Button {
                            focus = i
                            tab = 2
                        } label:{
                            HStack(spacing:14) {
                                VStack(spacing:4) {
                                    Text(p.titles[i]).font(.label(16,.bold)).strikethrough(done).fixedSize(horizontal:false,vertical:true)
                                    if running, let s = store.data.session {
                                        TimelineView(.periodic(from:.now,by:1)) { c in
                                            Text(s.left(c.date) == 0 ? "Time’s up" : "\(s.started == nil ? "Paused":"In progress") · \(duration(s.left(c.date)))").foregroundStyle(hues[i]).font(.label(14)).monospacedDigit()
                                        }
                                    } else {
                                        Text("\(clock(p.times[i]))  ·  \(p.lengths[i]) min").foregroundStyle(Color.ash).font(.label(14))
                                    }
                                }.multilineTextAlignment(.center)
                                
                            }.frame(maxWidth:.infinity).contentShape(Rectangle())
                        }.accessibilityIdentifier("session\(i)")
                        Button {withAnimation{store.toggle(i)}} label:{
                            Image(systemName:done ? "checkmark.circle.fill":"circle").contentTransition(.symbolEffect(.replace)).symbolEffect(.bounce,value:done).font(.system(size:24,weight:.regular)).foregroundStyle(done ? Color.leaf:Color(white:0.73)).frame(width:44,height:54)
                        }.accessibilityLabel(done ? "Undo \(labels[i])":"Complete \(labels[i])")
                    }.padding(.horizontal,8)
                }
                }.padding(.vertical,6).background(Color.panel,in:RoundedRectangle(cornerRadius:20))
                Button {extras = true} label:{
                    Label("Challenges & extra tasks",systemImage:"plus.circle").small(14).foregroundStyle(Color.violet).frame(minHeight:44)
                }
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
        }.landscapeTop(scene).sensoryFeedback(.success,trigger:store.done.count){$1 > $0}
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
                        Text(task.title).strikethrough(task.done).multilineTextAlignment(.center)

                    }.contentShape(Rectangle())
                }.accessibilityLabel(task.title).accessibilityValue(task.done ? "Done":"Open")
                if canEdit {
                    Button {
                        store.updateTasks(store.tasks(for:key).filter{$0.id != task.id},for:key)
                    } label:{Image(systemName:"trash").foregroundStyle(.red).frame(width:40,height:44)}.accessibilityLabel("Delete "+task.title)
                }
            }.padding(.vertical,5).tile()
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
                Text("Extra tasks").headline(22).padding(.top,4)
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
            }.landscapeTop(.forest).scrollDismissesKeyboard(.interactively)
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
            }.landscapeTop(.forest).environment(\.landscapeScene,.forest).navigationBarTitleDisplayMode(.inline)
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
                    .background {
                        if entry.text.isEmpty {
                            Canvas { context,size in
                                for y in stride(from:CGFloat(30),to:size.height,by:30) {
                                    context.fill(Path(CGRect(x:0,y:y,width:size.width,height:1)),with:.color(.white.opacity(0.065)))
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
