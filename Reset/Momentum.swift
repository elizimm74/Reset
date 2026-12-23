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
extension Profile {
    var startingCharge:Int {Charge.start(scrollMinutes:screenMinutes,feeling:feeling)}
    var dailyChores:[String] {chores ?? Charge.defaultChores}
}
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
    func charge(for key:String) -> Int {
        let record = data.log[key]
        let p = record?.profile ?? profile
        let known = Set(challenges.map(\.id))
        let chores = (data.chores?[key] ?? []).intersection(p.dailyChores)
        let extras = tasks(for:key).filter(\.done)
        let dares = (data.challenges?[key] ?? []).intersection(known)
        var points = (record?.done.count ?? 0)*Charge.session
        points += chores.count*Charge.chore
        points += dares.count*Charge.challenge
        points += extras.count*Charge.task
        if !entry(for:key).text.clean.isEmpty {points += Charge.journal}
        return Charge.level(start:p.startingCharge,points:points)
    }
    var charge:Int {charge(for:id)}
    var choresDone:Set<String> {data.chores?[id] ?? []}
    func toggleChore(_ name:String) {
        var done = choresDone
        if !done.insert(name).inserted {done.remove(name)}
        if data.chores == nil {data.chores = [:]}
        data.chores?[id] = done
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
            HStack(spacing:10) {
                Image(systemName:"bolt.fill").foregroundStyle(Color.violet).symbolEffect(.bounce,value:pulse).accessibilityHidden(true)
                Text("Level \(store.level)").small(15)
                Text("\(store.xp) XP").small(15).foregroundStyle(Color.ash).contentTransition(.numericText())
            }
            Meter(value:Double(store.xp%200)/200,color:.violet,height:8)
        }.padding(16).background(Color.panel,in:RoundedRectangle(cornerRadius:24))
            .animation(.smooth,value:store.xp)
            .onChange(of:store.xp){old,new in if new > old && !still {pulse += 1}}
    }
}
struct ChallengeDeck:View {
    @EnvironmentObject var store:Store
    @State private var selected:Challenge?
    @Namespace private var glass
    @Environment(\.accessibilityReduceMotion) private var still
    private var motion:Animation? {still ? nil:.bouncy(duration:0.45)}
    var body:some View {
        VStack(spacing:10) {
            VStack(spacing:4) {
                Text("Daily challenges").headline(24)

                Text("Each one charges Tor and adds 10 XP.").font(.label(14)).foregroundStyle(Color.leaf)
            }
            // A card opens in place: the glass of the one you tap grows to hold the details.
            GlassGroup(spacing:8) {
                if let c = selected {
                    VStack(spacing:8) {
                        VStack(spacing:10) {
                            Image(systemName:c.icon).icon(24,.medium).foregroundStyle(Color.violet).accessibilityHidden(true)
                            Text(c.title).headline(28).fixedSize(horizontal:false,vertical:true)
                            Text(c.detail).font(.label(16)).fixedSize(horizontal:false,vertical:true)
                        }.padding(20).frame(maxWidth:.infinity).resetGlass().morph(c.id,in:glass)
                        HStack(spacing:8) {
                            Button {withAnimation(motion) {selected = nil}} label:{
                                Image(systemName:"chevron.left").icon(17,.semibold).frame(width:76).frame(minHeight:52).resetGlass(26)
                            }.accessibilityLabel("All challenges")
                            Action(title:store.challengeDone.contains(c.id) ? "Undo challenge":"Complete challenge",icon:"checkmark") {
                                withAnimation(motion) {store.toggleChallenge(c.id);selected = nil}
                            }
                        }
                    }
                } else {
                    HStack(spacing:8) {
                        ForEach(Array(store.dailyChallenges.enumerated()),id:\.element.id){index,c in
                            let done = store.challengeDone.contains(c.id)
                            Button {withAnimation(motion) {selected = c}} label:{
                                VStack(spacing:10) {
                                    HStack {
                                        Image(systemName:done ? "checkmark.square.fill":c.icon).icon(18,.medium)
                                        Text(done ? "Done":"+\(Charge.worth(Charge.challenge,start:store.profile.startingCharge))%").small(13)
                                    }.foregroundStyle(done ? Color.leaf:hues[index])
                                    Text(c.title).font(.label(13,.semibold)).multilineTextAlignment(.center).fixedSize(horizontal:false,vertical:true)
                                }.padding(11).frame(maxWidth:.infinity,minHeight:104)
                                    .foregroundStyle(Color.ink).resetGlass(tint:done ? .mintWash:nil,strength:1)
                            }.morph(c.id,in:glass).accessibilityIdentifier("challenge-\(c.id)")
                        }
                    }
                }
            }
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
            Text("Tor’s last seven days").headline(24).padding(.top,6)
            HStack(alignment:.bottom,spacing:10) {
                ForEach(dates,id:\.self){date in
                    let key = dayKey(date)
                    // Days before Reset was installed stay empty.
                    let level = date < Calendar.current.startOfDay(for:store.data.start) ? 0:store.charge(for:key)
                    VStack(spacing:6) {
                        Text(level == 0 ? " ":"\(level)").small(12).foregroundStyle(level == 100 ? Color.leaf:Color.ash).monospacedDigit()
                        ZStack(alignment:.bottom) {
                            RoundedRectangle(cornerRadius:7).fill(Color.panel)
                            RoundedRectangle(cornerRadius:7).fill(level == 100 ? Color.leaf:Color.violet)
                                .frame(height:110*CGFloat(level)/100)
                        }.frame(height:110)
                        Text(date.formatted(.dateTime.weekday(.narrow))).small(13)
                    }.frame(maxWidth:.infinity).accessibilityElement(children:.ignore)
                        .accessibilityLabel(date.formatted(.dateTime.weekday(.wide))).accessibilityValue("\(level) percent")
                }
            }
            HStack(spacing:8) {
                stat(store.streak,"Day streak")
                stat(store.totalSessions,"Sessions")
                stat(store.data.log.values.filter{$0.done.count==3}.count,"Full days")
            }.padding(.top,6)
            Button("All-time totals & XP"){rules = true}
                .font(.label(15,.semibold)).foregroundStyle(Color.violet).frame(minHeight:44)
        }.sheet(isPresented:$rules) {
            ScrollView(showsIndicators:false) {
                VStack(spacing:16) {
                    MountainHeader(scene:.summit,caption:"Level \(store.level)",title:"All-time totals",framing:.compact)
                        .padding(.horizontal,-20)
                    let records = store.data.log.values
                    HStack {
                        stat(store.level,"Level")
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
            }.presentationDetents([.large]).presentationDragIndicator(.visible).presentationBackground(Color.paper)
        }
    }
    func stat(_ n:Int,_ text:String) -> some View {
        VStack(spacing:4) {
            Text("\(n)").headline(32).foregroundStyle(Color.violet)
            Text(text).font(.label(14)).foregroundStyle(Color.ash)
        }.frame(maxWidth:.infinity)
    }
}
