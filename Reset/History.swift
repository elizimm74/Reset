import SwiftUI

struct History: View {
    @EnvironmentObject var store: Store
    @State private var page = 0
    @State var selected = Date()
    @State var offset = 0
    let cal = Calendar.current
    var scene:Landscape { page == 0 ? .summit : page == 1 ? .glacier : .bloom }
    var body: some View {
        ScrollView(showsIndicators:false) {
            content.padding(.horizontal,18).padding(.bottom,18)
        }.resetScrollSurface()
    }
    var content: some View {
        let selectedDay = dayKey(selected)
        let record = store.data.log[selectedDay]
        let end = cal.date(byAdding:.day,value:-offset*28,to:store.today)!
        let start = cal.date(byAdding:.day,value:-27,to:end)!
        return VStack(spacing:16) {
            MountainHeader(scene:scene,caption:"Day \(store.day)",title:"Progress").padding(.horizontal,-18)
            SceneSelector(label:"Progress view",options:["Week","Calendar","Challenge"],scene:scene,selection:$page)
            if page == 0 {
                WeeklyInsight()
            } else if page == 2 {
                WeekInvite(profile:store.profile,tracking:true)
            } else {
                HStack {
                    Button {offset += 1; selected = cal.date(byAdding:.day,value:-1,to:start)!} label: {Image(systemName:"chevron.left").frame(width:38,height:44)}.disabled(start <= store.data.start)
                    Spacer()
                    Text(start.formatted(.dateTime.month().day())+" – "+end.formatted(.dateTime.month().day())).font(.label(16,.semibold))
                    Spacer()
                    Button {offset -= 1; selected = cal.date(byAdding:.day,value:28,to:end)!} label: {Image(systemName:"chevron.right").frame(width:38,height:44)}.disabled(offset == 0)
                }
                LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:5),count:7),spacing:8) {
                    ForEach(0..<28,id:\.self) { i in
                        let d = cal.date(byAdding:.day,value:i,to:start)!
                        let key = dayKey(d)
                        let done = store.data.log[key]?.done ?? []
                        Button {withAnimation(.snappy){selected = d}} label: {
                            VStack(spacing:6) {
                                Text("\(cal.component(.day,from:d))").font(.label(15,.medium))
                                HStack(spacing:3) {
                                    ForEach(0..<3) { j in Circle().fill(done.contains(j) ? hues[j]:.line).frame(width:5,height:5) }
                                }
                            }.frame(maxWidth:.infinity,minHeight:48).background(key == selectedDay ? scene.accent.opacity(0.17):Color.panel,in:RoundedRectangle(cornerRadius:10)).foregroundStyle(key == selectedDay ? scene.accent:.ink)

                        }.accessibilityLabel("\(d.formatted(date:.long,time:.omitted)), \(done.count) complete")
                    }
                }
                Text(selected.formatted(date:.long,time:.omitted)).font(.label(16,.bold)).id(selectedDay).transition(.push(from:.trailing))
                if let record {
                    ForEach(record.profile.order,id:\.self) { i in
                        HStack {
                            Image(systemName:record.done.contains(i) ? "checkmark.circle.fill":"circle").foregroundStyle(hues[i])
                            Text(record.profile.titles[i])
                            Spacer()
                            Text("\(record.profile.lengths[i]) min").foregroundStyle(Color.ash)
                        }
                    }
                } else { Text("No activities logged.").foregroundStyle(Color.ash) }
                Text("Plan minutes count the scheduled length of each completed activity.").font(.label(13)).foregroundStyle(Color.ash)
            }
        }.foregroundStyle(Color.ink)
    }
}
