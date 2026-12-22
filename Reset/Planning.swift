import SwiftUI

func timeBinding(_ value:Binding<Int>) -> Binding<Date> {
    let cal = Calendar.current
    let base = cal.startOfDay(for:Date(timeIntervalSince1970:86400*100))
    return Binding(get:{ cal.date(byAdding:.minute,value:value.wrappedValue,to:base)! },set:{
        value.wrappedValue = cal.component(.hour,from:$0)*60 + cal.component(.minute,from:$0)
    })
}
struct TimeChoice: View {
    let label:String
    @Binding var minutes:Int
    var prominent = false
    @State private var editing = false
    @Namespace private var glass
    @Environment(\.landscapeScene) private var scene

    var body:some View {
        Button { editing = true } label:{
            HStack(spacing:8) {
                Text(clock(minutes)).font(prominent ? .display(28):.label(16,.bold))
                    .monospacedDigit().fixedSize(horizontal:true,vertical:true)
                Image(systemName:"chevron.up.chevron.down").icon(12,.semibold)
            }
            .padding(.horizontal,prominent ? 22:13).frame(minHeight:prominent ? 50:44)
            .foregroundStyle(prominent ? scene.accent:.ink)
            .soft(prominent ? scene.accent.opacity(0.13):.line,radius:22)
        }.buttonStyle(Press()).morphSource("time",in:glass).accessibilityLabel(label).accessibilityValue(clock(minutes))
        .accessibilityHint("Opens the time picker")
        .sheet(isPresented:$editing) {
            VStack(spacing:8) {
                Text(label).font(.display(24)).padding(.top,16)
                DatePicker(label,selection:timeBinding($minutes),displayedComponents:.hourAndMinute)
                    .datePickerStyle(.wheel).labelsHidden().frame(maxWidth:.infinity)
                Action(title:"Done",icon:"checkmark") { editing = false }
            }.padding(.horizontal,20).padding(.vertical,12)
                .presentationDetents([.height(365)]).sheetSurface().morphSheet("time",in:glass)
        }
    }
}
struct Budget: View {
    @Binding var p: Profile
    var body: some View {
        VStack(spacing:14) {
            GlassGroup(spacing:5) { HStack(spacing:5) {
                ForEach([15,30,45,60,90],id:\.self) { n in
                    Button { withAnimation { p.minutes = n } } label: {
                        Text("\(n)").font(.label(16,.semibold)).frame(maxWidth:.infinity,minHeight:44)
                            .foregroundStyle(n == p.minutes ? Color.leaf:.ink)
                            .soft(n == p.minutes ? .mintWash:.panel,tint:n == p.minutes ? .leaf:nil,radius:20)
                    }.accessibilityLabel("\(n) minutes").buttonStyle(Press())
                }
            } }.sensoryFeedback(.selection,trigger:p.minutes)
            Text("\(p.minutes) minutes a day").small(15).foregroundStyle(Color.ash)
            GeometryReader { g in
                HStack(spacing:3) {
                    ForEach(0..<3) { i in
                        Rectangle().fill(lights[i]).frame(width:(g.size.width-6)*CGFloat(p.lengths[i])/CGFloat(p.minutes))
                    }
                }.clipShape(RoundedRectangle(cornerRadius:4))
            }.frame(height:12)
            ForEach(0..<3) { i in
                HStack {
                    Image(systemName:icons[i]).frame(width:26).foregroundStyle(hues[i])
                    Text(labels[i])

                    Text("\(p.lengths[i]) min").monospacedDigit()
                }
            }
        }
    }
}
struct Schedule: View {
    @Binding var p: Profile
    var body: some View {
        VStack(spacing:12) {
            ForEach(0..<3) { i in
                HStack {
                    VStack(spacing:5) {
                        Text(labels[i]).font(.label(16,.semibold))
                        Text("\(p.lengths[i]) min").font(.label(14)).foregroundStyle(hues[i])
                    }

                    TimeChoice(label:labels[i],minutes:$p.times[i])
                }.padding(.vertical,10).tile()
            }
            if !p.valid {
                Text("Start with movement, keep the blocks separate and finish before midnight.").foregroundStyle(Color.red).font(.label(14))
            }
        }
    }
}
struct PlanList: View {
    var p: Profile
    var body: some View {
        VStack(spacing:12) {
            ForEach(p.order,id:\.self) { i in
                HStack(spacing:14) {
                    Image(systemName:icons[i]).frame(width:30).foregroundStyle(hues[i]).font(.title2)
                    VStack(spacing:3) {
                        Text(p.titles[i]).font(.label(16,.bold)).fixedSize(horizontal:false,vertical:true)
                        Text("\(clock(p.times[i])), \(p.lengths[i]) min").font(.label(14)).foregroundStyle(Color.ash)
                    }.frame(maxWidth:.infinity)
                    Color.clear.frame(width:30,height:1)
                }.padding(.vertical,10).tile()
            }
        }
    }
}
