import SwiftUI
import UserNotifications

enum Goal: String, CaseIterable, Codable {
    case business = "Start a business", creative = "Make more art", energy = "Move more often", career = "Change careers"
    case body = "Get in shape", work = "Get ahead at work", study = "Stay on top of school", skill = "Learn a skill", routine = "Build consistency"
    var slot: Int? {
        switch self { case .body,.energy: 0; case .work,.study,.business,.career: 1; case .skill,.creative: 2; case .routine: nil }
    }
    var icon: String {
        switch self { case .business:"storefront"; case .creative:"paintpalette"; case .energy:"figure.walk"; case .career:"person.crop.square"; case .body: "dumbbell"; case .work: "briefcase"; case .study: "book"; case .skill: "hammer"; case .routine: "repeat" }
    }
    var focus: [String] {
        switch self {
        case .business: ["Plan my launch","Interview customers","Prototype my idea"]
        case .career: ["Update my resume","Practice interviews","Research companies"]
        case .creative: ["Plan a shoot","Outline a story","Sketch a concept"]
        case .study: ["Review class notes", "Work on an assignment", "Study for an exam"]
        case .work: ["Build my portfolio", "Find new clients", "Finish a project"]
        default: ["Finish a project", "Study for an exam", "Build my business"]
        }
    }
}
enum Barrier: String, CaseIterable, Codable {
    case perfection = "I overthink the first step", interruptions = "I get interrupted", tired = "I run out of energy"
    case phone = "I lose time scrolling", snooze = "I keep hitting snooze", overwhelm = "I take on too much", plans = "I go out and skip my plans", bored = "I quit when I get bored"
    var icon: String {
        switch self { case .perfection:"pencil";case .interruptions:"bell.slash";case .tired:"battery.25";case .phone: "iphone"; case .snooze: "alarm"; case .overwhelm: "square.stack.3d.up"; case .plans: "moon.stars"; case .bored: "arrow.triangle.2.circlepath" }
    }
    var title: String {
        switch self { case .perfection:"Make a rough draft.";case .interruptions:"Leave a bookmark.";case .tired:"Start small.";case .phone: "Take back the first scroll."; case .snooze: "Get on your feet."; case .overwhelm: "Make the list smaller."; case .plans: "Go out with a win."; case .bored: "Keep showing up." }
    }
    var cue: String {
        switch self {
        case .perfection:"Make one rough version before you edit anything."
        case .interruptions:"Before stepping away, write down the next action so you can restart."
        case .tired:"Start with two easy minutes. Take a break if you need one."
        case .phone: "Leave your phone face down until you’ve finished moving."
        case .snooze: "Set your alarm across the room tonight. Put your shoes next to it."
        case .overwhelm: "Pick the smallest piece you can finish today. Leave the rest for tomorrow."
        case .plans: "Get your practice in before you go out. Give it an earlier spot in your day."
        case .bored: "Repeat yesterday’s exercise with one small change. Write down what got easier."
        }
    }
    var slot: Int { switch self { case .phone,.snooze: 0; case .overwhelm,.perfection,.interruptions: 1; case .plans,.bored,.tired: 2 } }
}
enum Move: String, CaseIterable, Codable {
    case run = "Go running", cycle = "Cycling", yoga = "Yoga", dance = "Dance", sport = "Sports drills", swim = "Swimming"
    case walk = "Take a brisk walk", lift = "Strength training", stretch = "Stretch & move", own = "Do my own workout"
    var icon: String { switch self { case .run:"figure.run";case .cycle:"bicycle";case .yoga:"figure.yoga";case .dance:"figure.dance";case .sport:"soccerball";case .swim:"figure.pool.swim";case .walk: "figure.walk"; case .lift: "dumbbell"; case .stretch: "figure.flexibility"; case .own: "figure.run" } }
    var tip: String {
        switch self {
        case .run:"Choose a familiar route and start at an easy pace."
        case .cycle:"Check your bike and pick a short route."
        case .yoga:"Set out your mat and start with a familiar pose."
        case .dance:"Pick a song and repeat one short sequence."
        case .sport:"Choose one drill and count your clean repetitions."
        case .swim:"Choose a familiar stroke and start with an easy lap."
        case .walk: "Step outside or walk indoors. Turn around halfway through your time."
        case .lift: "Warm up, then start with a familiar lift. Keep track of your sets and take breaks as needed."
        case .stretch: "Start with shoulder rolls. Move slowly through a comfortable range of motion."
        case .own: "Get your gear ready. Warm up and start the first part of your usual routine."
        }
    }
}

struct Profile: Codable, Equatable {
    var feeling: String?
    var chores: [String]?
    var tone: Tone?
    var customSoundID: UUID?
    var wakeAlarm: Bool?
    var starter: Int?
    var rule: String?
    var wantsAlerts: Bool?
    var why: String?
    var screenMinutes: Int?
    var redirect: Int?
    var place: String?
    var nextAction: String?
    var level: String?
    var milestone: String?
    var checkIn: String?
    var name = ""
    var goal: Goal = .routine
    var barrier: Barrier = .phone
    var move: Move = .walk
    var focus = ""
    var skill = ""
    var minutes = 30
    var times = [420, 540, 1140]
    var greeting: String { name.clean.isEmpty ? "you" : name.clean }
    var lengths: [Int] {
        let base = minutes / (goal.slot == nil ? 3 : 4)
        return (0..<3).map { $0 == (goal.slot ?? 1) ? minutes - 2 * base : base }
    }
    var titles: [String] { [move.rawValue, focus.clean.isEmpty ? goal.focus[0] : focus.clean, skill.clean.isEmpty ? "Coding" : skill.clean] }
    var order: [Int] { times.indices.sorted { times[$0] < times[$1] } }
    var valid: Bool {
        let ids = order
        return ids.indices.allSatisfy { i in
            let end = times[ids[i]] + lengths[ids[i]]
            return end <= (i == 2 ? 1440 : times[ids[i+1]])
        } && ids.first == 0
    }
    func tip(_ slot: Int, day: Int) -> String {
        let work = ["Choose one thing to finish. Close the other tabs and start with the first line.", "Open yesterday’s work. Take the next unfinished step before checking messages.", "Pick a clear finish line for this session. Save a note about what to tackle tomorrow."]
        let skills = practice
        let location = place.map { "Location · \($0)\n" } ?? ""
        let first = nextAction?.clean ?? ""
        let lead = first.isEmpty || day != 0 ? "" : "Start here · \(first)\n"

        let target = milestone?.clean ?? ""
        return [location + move.tip, lead + work[day % 3], (target.isEmpty ? "" : "Goal · \(target)\n") + skills[day%7]][slot]
    }
}
let labels = ["Wake & move","Deep work","Skill practice"]
let icons = ["sunrise.fill","scope","bolt.fill"]
extension String {
    var clean: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
func clock(_ value: Int) -> String {
    String(format: "%d:%02d %@", (value/60+11)%12+1, value%60, value < 720 ? "AM":"PM")
}
func dayKey(_ date: Date) -> String {
    let c = Calendar.current.dateComponents([.year,.month,.day], from: date)
    return "\(c.year!)-\(c.month!)-\(c.day!)"
}
struct Record: Codable {
    var profile: Profile
    var done: Set<Int> = []
    var total: Int { done.reduce(0){ $0 + profile.lengths[$1] } }
}
struct Session: Codable {
    var token:String?
    var total: TimeInterval?
    var day: String
    var slot: Int
    var remaining: TimeInterval
    var started: Date?
    func left(_ now: Date) -> TimeInterval {
        max(0,remaining - max(0,now.timeIntervalSince(started ?? now)))
    }
}
struct Extra: Codable, Identifiable {
    var id = UUID()
    var title: String
    var done = false
}
struct Entry: Codable {
    var title:String?
    var prompt:String?
    var mood: Int?
    var text = ""
}
struct StateData: Codable {
    var sounds: [ImportedSound]?
    var challengeStart:Date?
    var chores: [String:Set<String>]?
    var challenges: [String:Set<String>]?
    var entries: [String:Entry]?
    var tasks: [String:[Extra]]?
    var version: Int?
    var draft = Profile()
    var page = 0
    var active: Profile?
    var start = Date()
    var log: [String:Record] = [:]
    var session: Session?
    var reminders = false
}
class Store: ObservableObject {
    var liveTask:Task<Void,Never>?
    var liveEnabled = false
    let soundDirectory:URL
    private let defaults: UserDefaults
    private let key = "reset.profile.v1"
    @Published var data: StateData {
        didSet { if let bytes = try? JSONEncoder().encode(data) { defaults.set(bytes,forKey:key) } }
    }
    @Published var today = Date()
    @Published var notice: String?
    var id: String { dayKey(today) }
    var day: Int { max(1,(Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for:data.start), to: Calendar.current.startOfDay(for:today)).day ?? 0)+1) }
    var profile: Profile { data.active ?? data.draft }
    var done: Set<Int> { data.log[id]?.done ?? [] }
    var streak: Int {
        let cal = Calendar.current
        var d = cal.startOfDay(for: today)
        if done.count != 3 { d = cal.date(byAdding:.day,value:-1,to:d)! }
        var n = 0
        while data.log[dayKey(d)]?.done.count == 3 {
            n += 1
            d = cal.date(byAdding:.day,value:-1,to:d)!
        }
        return n
    }
    init(defaults: UserDefaults = .standard, soundDirectory:URL = ImportedSound.directory) {
        self.soundDirectory = soundDirectory
        self.defaults = defaults
        liveEnabled = defaults === UserDefaults.standard || ProcessInfo.processInfo.arguments.contains("-resetUITest")
        data = (try? JSONDecoder().decode(StateData.self,from: defaults.data(forKey:key) ?? Data())) ?? StateData()
        // Setup pages were renumbered in version 4, so an unfinished setup starts over.
        if data.version != 4 {
            data.page = 0
            data.version = 4
            defaults.set(try? JSONEncoder().encode(data),forKey:key)
        }
        refresh()
    }
    func refresh(_ date: Date = Date()) {
        today = date
        if let s = data.session, s.day != id { clearTimer() }
        if let s = data.session, s.token == nil {data.session?.token = UUID().uuidString}
    }
    func tasks(for key:String) -> [Extra] { data.tasks?[key] ?? [] }
    func updateTasks(_ tasks:[Extra], for key:String) {
        if data.tasks == nil { data.tasks = [:] }
        data.tasks?[key] = tasks
    }
    func entry(for key:String) -> Entry { data.entries?[key] ?? Entry() }
    func save(_ entry:Entry, for key:String) {
        if data.entries == nil { data.entries = [:] }
        data.entries?[key] = entry.mood == nil && entry.prompt == nil && entry.text.clean.isEmpty && (entry.title ?? "").clean.isEmpty ? nil : entry
    }
    func logStarter() {
        let title = starters[data.draft.starter ?? 0].task
        var tasks = tasks(for:id)
        if !tasks.contains(where:{$0.title == title && $0.done}) {
            tasks.append(Extra(title:title,done:true))
            updateTasks(tasks,for:id)
        }
    }
    func commit(_ proposed: Profile) {
        guard proposed.valid else { return }
        var p = proposed
        if p.customSoundID != nil && soundFile(for:p) == nil {
            p.choose(nil)
            notice = "The imported sound is missing. Reset switched to the system sound. You can import it again in Plan."
        }
        if data.active == nil { data.start = today; data.challengeStart = today }
        if profile.titles != p.titles || profile.lengths != p.lengths { clearTimer() }
        var record = data.log[id] ?? Record(profile:p)
        for i in record.done where p.titles[i] != record.profile.titles[i] || p.lengths[i] != record.profile.lengths[i] {
            record.done.remove(i)
        }
        record.profile = p
        data.log[id] = record
        let updateAlarm = data.active?.wakeAlarm == true || p.wakeAlarm == true
        data.active = p
        data.draft = p
        if updateAlarm {syncWakeAlarm()}
        data.page = 0
        if data.reminders { remind(true) }
    }
    func toggle(_ slot: Int) {
        var r = data.log[id] ?? Record(profile:profile)
        if !r.done.insert(slot).inserted { r.done.remove(slot) }
        data.log[id] = r
        if data.session?.slot == slot { clearTimer() }
    }
    let center = UNUserNotificationCenter.current()
    func clearTimer() {
        center.removePendingNotificationRequests(withIdentifiers:["timer"])
        data.session = nil
        syncLiveTimer()
    }
    func timer(_ slot: Int, minutes: Int? = nil) {
        let now = Date()
        let seconds = Double((minutes ?? profile.lengths[slot])*60)
        guard data.session == nil || data.session?.slot == slot else { return }
        var s = data.session ?? Session(total:seconds,day:id,slot:slot,remaining:seconds)
        if s.started != nil && s.left(now)>0 {
            s.remaining = s.left(now)
            s.started = nil
            center.removePendingNotificationRequests(withIdentifiers:["timer"])
        } else {
            if s.left(now) == 0 { s.token = nil; s.remaining = s.total ?? seconds }
            s.started = now
            if data.reminders, let request = timerAlert(for:s,now:now) { center.add(request) }
        }
        if s.token == nil {s.token = UUID().uuidString}
        data.session = s
        syncLiveTimer()
    }
    var notificationSound: UNNotificationSound {
        soundFile(for:profile).map {UNNotificationSound(named:.init($0))} ?? .default
    }
    func timerAlert(for session:Session,now:Date) -> UNNotificationRequest? {
        let remaining = session.left(now)
        guard session.started != nil, remaining > 0 else { return nil }
        let content = UNMutableNotificationContent()
        content.title = "Time’s up"
        content.body = "Check off your \(labels[session.slot].lowercased()) session in Reset."
        content.sound = notificationSound
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval:max(1,remaining),repeats:false)
        return UNNotificationRequest(identifier:"timer",content:content,trigger:trigger)
    }
    func remind(_ on: Bool) {
        center.removePendingNotificationRequests(withIdentifiers: (0..<3).map{"block\($0)"})
        data.reminders = on
        if !on { center.removePendingNotificationRequests(withIdentifiers:["timer"]); return }
        Task { @MainActor in
            do {
                guard try await center.requestAuthorization(options:[.alert,.sound]) else {
                    data.reminders = false
                    notice = "Allow notifications for Reset in iPhone Settings to get reminders."
                    return
                }
                guard data.reminders else { return }
                if let session = data.session, let request = timerAlert(for:session,now:Date()) {
                    try await center.add(request)
                }
                for i in 0..<3 {
                    guard data.reminders else {return}
                    let c = UNMutableNotificationContent()
                    let t = profile.times[i]
                    c.title = labels[i]
                    c.body = "\(profile.titles[i]) · \(profile.lengths[i]) min"
                    c.sound = notificationSound
                    let trigger = UNCalendarNotificationTrigger(dateMatching:DateComponents(hour:t/60,minute:t%60),repeats:true)
                    try await center.add(UNNotificationRequest(identifier:"block\(i)",content:c,trigger:trigger))
                }
            } catch { remind(false); notice = error.localizedDescription }
        }
    }
}

@main
struct ResetApp: App {
    @Environment(\.scenePhase) var scene
    @StateObject var store: Store
    init() {
        ResetType.register()
        let test = ProcessInfo.processInfo.arguments.contains("-resetUITest")
        let d = test ? UserDefaults(suiteName:"reset.uitests")! : .standard
        if test { d.removePersistentDomain(forName:"reset.uitests") }
        let store = Store(defaults:d)
        if test && ProcessInfo.processInfo.arguments.contains("-testTimeEstimate") {store.data.page = Setup.Page.scrolling.rawValue}
        if test && ProcessInfo.processInfo.arguments.contains("-testWakeSetup") {store.data.page = Setup.Page.wake.rawValue}
        if ProcessInfo.processInfo.arguments.contains("-showResetSetup"), var current = store.data.active {
            current.wantsAlerts = store.data.reminders
            store.data.draft = current
            store.data.page = 0
        }
        Store.running = store
        _store = StateObject(wrappedValue:store)
    }
    var body: some Scene {
        WindowGroup {
            Group {
                if store.data.active != nil { Home() }
                else { Setup() }
            }
            .background(Color.paper.ignoresSafeArea())
            .font(.label(16,.medium))
            .environmentObject(store)
            .preferredColorScheme(store.data.active == nil ? .light:.dark)
            .tint(.violet)
            .onChange(of:scene) { if scene == .active { store.refresh();store.syncLiveTimer() } }
            .onReceive(NotificationCenter.default.publisher(for:.NSCalendarDayChanged)) { _ in store.refresh() }
        }
    }
}
