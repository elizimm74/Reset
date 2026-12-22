import SwiftUI

struct Challenge: Identifiable {
    let id:String
    let title:String
    let icon:String
    let detail:String
}
let challenges = [
    Challenge(id:"clear",title:"Clear your workspace",icon:"square.stack.3d.up",detail:"Put three things away and clear enough room for your next session."),
    Challenge(id:"phone",title:"Make room for focus",icon:"iphone.slash",detail:"Silence notifications from one distracting app for the rest of today."),
    Challenge(id:"prepare",title:"Prepare tomorrow",icon:"sunrise",detail:"Lay out what you need for tomorrow’s movement session."),
    Challenge(id:"learn",title:"Keep one lesson",icon:"lightbulb",detail:"Write down one useful thing you learned today, somewhere you can find it again."),
    Challenge(id:"finish",title:"Close an open loop",icon:"checkmark.seal",detail:"Finish a small task you’ve been putting off. Pick something that takes under five minutes."),
    Challenge(id:"outside",title:"Take a screen break",icon:"leaf",detail:"Look away from your screen and take a short break somewhere comfortable.")
]
extension Store {
    var dailyChallenges:[Challenge] {
        let ordinal = Calendar.current.ordinality(of:.day,in:.era,for:today) ?? 0
        return (0..<3).map{ challenges[(ordinal+$0)%challenges.count] }
    }
    var challengeDone:Set<String> { data.challenges?[id] ?? [] }
    func toggleChallenge(_ key:String) {
        guard challenges.contains(where:{$0.id == key}) else {return}
        if data.challenges == nil {data.challenges = [:]}
        var complete = challengeDone
        if !complete.insert(key).inserted {complete.remove(key)}
        data.challenges?[id] = complete
    }
    var xp:Int {
        let routine = data.log.values.reduce(0){$0 + $1.done.count*20 + ($1.done.count==3 ? 20:0)}
        let journal = (data.entries ?? [:]).values.filter{!$0.text.clean.isEmpty}.count*10
        let valid = Set(challenges.map(\.id))
        let bonus = (data.challenges ?? [:]).values.reduce(0){$0 + $1.intersection(valid).count*10}
        return routine + journal + bonus
    }
    var level:Int {xp/200+1}
    var totalSessions:Int {data.log.values.reduce(0){$0+$1.done.count}}
}

struct Momentum:View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var pulse = 0
    @EnvironmentObject var store:Store
    var body:some View {
        VStack(spacing:10) {
            HStack {
                Image(systemName:"bolt.fill").foregroundStyle(Color.violet)
                    .symbolEffect(.bounce,value:pulse)
                    .overlay {
                        ForEach(0..<8){i in
                            Capsule().fill(hues[i%3]).frame(width:3,height:6)
                                .phaseAnimator([0,1,2],trigger:pulse){ mark,phase in
                                    mark.opacity(phase == 1 ? 1:0).offset(y:phase == 0 ? -6:phase == 1 ? -15:-23)
                                } animation:{ phase in phase == 0 ? nil:.easeOut(duration:0.22) }
                                .rotationEffect(.degrees(Double(i)*45))
                        }.allowsHitTesting(false)
                    }
                Text("LEVEL \(store.level)").small(12)

                Text("\(store.xp) XP").small(12).contentTransition(.numericText())
                Text("·  \(store.streak)-day streak").font(.label(12)).foregroundStyle(.white.opacity(0.65))
            }
            GeometryReader {g in
                Capsule().fill(.white.opacity(0.13))
                Capsule().fill(Color.violet).frame(width:g.size.width*Double(store.xp%200)/200)
            }.frame(height:4)
        }.padding(14).foregroundStyle(.white).background(Color.panel,in:RoundedRectangle(cornerRadius:15))

            .animation(.smooth,value:store.xp)
            .onChange(of:store.xp){old,new in if new > old && !still {pulse += 1}}
    }
}
struct ChallengeDeck:View {
    @EnvironmentObject var store:Store
    @State private var selected:Challenge?
    var body:some View {
        VStack(spacing:10) {
            VStack(spacing:4) {
                Text("Daily challenges").headline(24)

                Text("Optional · +10 XP each").small(11).foregroundStyle(Color.leaf)
            }
            HStack(spacing:8) {
                ForEach(Array(store.dailyChallenges.enumerated()),id:\.element.id){index,c in
                    let done = store.challengeDone.contains(c.id)
                    let accent = [Color.blueInk,.violet,.white][index]
                    Button {selected = c} label:{
                        VStack(spacing:10) {
                            HStack {
                                Image(systemName:done ? "checkmark.circle.fill":c.icon).font(.system(size:18,weight:.medium))

                                Text(done ? "DONE":"+10").small(10)
                            }.foregroundStyle(done ? Color.leaf:accent)
                            Text(c.title).font(.label(12,.semibold)).multilineTextAlignment(.center).fixedSize(horizontal:false,vertical:true)
                        }.padding(11).frame(maxWidth:.infinity,minHeight:88,alignment:.center)
                            .foregroundStyle(Color.ink).background(done ? Color.mintWash:accent.opacity(0.12),in:RoundedRectangle(cornerRadius:16))

                    }.accessibilityIdentifier("challenge-\(c.id)")
                }
            }
        }.sheet(item:$selected){ c in
            VStack(spacing:16) {
                Badge(icon:c.icon,color:.white,side:48)
                Text(c.title).headline(30)
                Text(c.detail).foregroundStyle(Color.ash)
                Text("Complete this in your own time, then check it off.").font(.label(13)).foregroundStyle(Color.ash)
                Action(title:store.challengeDone.contains(c.id) ? "Undo challenge":"Complete challenge",icon:"checkmark") {
                    withAnimation {store.toggleChallenge(c.id)}
                    selected = nil
                }
            }.multilineTextAlignment(.center).padding(24).presentationDetents([.medium]).presentationDragIndicator(.visible)
        }.sensoryFeedback(.success,trigger:store.challengeDone.count){$1>$0}
    }
}

struct WeeklyInsight:View {
    @EnvironmentObject var store:Store
    @State private var rules = false
    var dates:[Date] {(0..<7).map{Calendar.current.date(byAdding:.day,value:$0-6,to:store.today)!}}
    var body:some View {
        VStack(spacing:14) {
            Momentum()
            HStack {
                Text("Last seven days").headline(23)
                Spacer()

                let sessions = dates.reduce(0){$0+(store.data.log[dayKey($1)]?.done.count ?? 0)}
                Text(sessions == 1 ? "1 session":"\(sessions) sessions").small(13).foregroundStyle(Color.violet)
            }
            HStack(alignment:.bottom,spacing:10) {
                ForEach(dates,id:\.self){date in
                    let prior = Calendar.current.compare(date,to:store.data.start,toGranularity:.day) == .orderedAscending
                    DayColumn(date:date,record:store.data.log[dayKey(date)],today:date == store.today,beforeStart:prior)
                }
            }
            HStack(spacing:8) {
                milestone("First session","flag.checkered",store.totalSessions>=1)
                milestone("Ten sessions","bolt.fill",store.totalSessions>=10)
                milestone("Three full days","crown",store.data.log.values.filter{$0.done.count==3}.count>=3)
            }
            Button("All-time totals & XP"){rules = true}
                .font(.label(15,.semibold)).foregroundStyle(Color.violet).frame(minHeight:44)
        }.sheet(isPresented:$rules) {
            ScrollView(showsIndicators:false) {
                VStack(spacing:16) {
                    MountainHeader(scene:.summit,caption:"Level \(store.level)",title:"All-time totals",framing:.compact)
                        .padding(.horizontal,-20)
                    let records = store.data.log.values
                    HStack {
                        stat(store.totalSessions,"Sessions")
                        stat(records.filter{$0.done.count == 3}.count,"Full days")
                        stat(records.reduce(0){$0+$1.total},"Plan min")
                    }
                    Text("How XP works").headline(25).padding(.top,6)
                    Text("Routine session  +20 XP\nAll three in a day  +20 bonus\nDaily challenge  +10 XP\nWritten journal entry  +10 XP")
                        .font(.label(16)).lineSpacing(5)
                    Text("Every 200 XP unlocks a new level. Undoing a completion removes its points. Checking it off again earns those points back once.")
                        .font(.label(14)).foregroundStyle(Color.ash)
                    Action(title:"Done",icon:"checkmark") { rules = false }
                }.padding(.horizontal,20).padding(.bottom,16).multilineTextAlignment(.center)
            }.presentationDetents([.large]).presentationDragIndicator(.visible).presentationBackground(Color.night)
        }
    }
    func stat(_ n:Int,_ text:String) -> some View {
        VStack(spacing:4) {
            Text("\(n)").headline(32).foregroundStyle(Color.violet)
            Text(text).font(.label(14)).foregroundStyle(Color.ash)
        }.frame(maxWidth:.infinity)
    }
    func milestone(_ title:String,_ icon:String,_ earned:Bool)->some View {
        VStack(spacing:8){
            Image(systemName:earned ? icon:"lock").foregroundStyle(earned ? Color.white:Color.ash)
            Text(title).font(.label(11,.medium)).multilineTextAlignment(.center)
        }.frame(maxWidth:.infinity,minHeight:72).background(Color.panel,in:RoundedRectangle(cornerRadius:14))
    }
}

private struct DayColumn:View {
    let date:Date
    let record:Record?
    let today:Bool
    let beforeStart:Bool
    var body:some View {
        let shares = record?.profile.shares ?? [33,34,33]
        let done = record?.done ?? []
        let score = done.reduce(0){$0 + shares[$1]}
        VStack(spacing:7) {
            Text(beforeStart ? "–" : "\(score)%").small(12).lineLimit(1).minimumScaleFactor(0.7)
                .foregroundStyle(score == 100 ? Color.leaf:.ash)
            VStack(spacing:3) {
                ForEach([2,1,0],id:\.self){slot in
                    RoundedRectangle(cornerRadius:5)
                        .fill(done.contains(slot) ? hues[slot]:Color.panel)
                        .frame(height:CGFloat(shares[slot])*0.8)
                }
            }
            .opacity(beforeStart ? 0.4 : 1)
            Text(date.formatted(.dateTime.weekday(.narrow))).small(12)
                .foregroundStyle(today ? Color.night:.ink)
                .frame(width:24,height:24).background(today ? Color.violet:.clear,in:Circle())
        }.frame(maxWidth:.infinity)
            .accessibilityElement(children:.ignore)
            .accessibilityLabel(date.formatted(date:.long,time:.omitted))
            .accessibilityValue(beforeStart ? "Before first day":"\(score) percent")
    }
}
