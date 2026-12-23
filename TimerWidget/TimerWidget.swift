import SwiftUI
import WidgetKit
import ActivityKit

typealias Context = ActivityViewContext<TimerAttributes>
struct ClockLabel: View {
    let state: TimerAttributes.ContentState
    var body: some View {
        Group {
            if let end = state.end {
                Text(timerInterval:end.addingTimeInterval(-state.total)...end,countsDown:true)
            } else {
                Text(String(format:"%02d:%02d",Int(ceil(state.remaining))/60,Int(ceil(state.remaining))%60))
            }
        }.monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
    }
}
struct TimerPanel: View {
    let context:Context
    /// White on the Lock Screen, like the app. The Dynamic Island is always black.
    var white = false
    var body:some View {
        let state = context.state
        HStack(spacing:16) {
            VStack(alignment:.leading,spacing:5) {
                Label(context.isStale ? "Time’s up" : state.end == nil ? "Reset · Paused" : "Reset · Focus",systemImage:"timer")
                    .font(.caption.bold()).foregroundStyle(white ? Color(red:0.07,green:0.47,blue:0.36):.mint)
                Text(state.title).font(.headline).lineLimit(1)
            }
            Spacer(minLength:0)
            ClockLabel(state:state).font(.title2.bold()).frame(width:92)
            if !context.isStale {
                Button(intent:ToggleResetTimer(context.attributes.token,resume:state.end == nil)) {
                    Image(systemName:state.end == nil ? "play.fill":"pause.fill").frame(width:32,height:32)
                }.buttonStyle(.borderedProminent).buttonBorderShape(.roundedRectangle(radius:9)).tint(.mint).foregroundStyle(.black)
                  .accessibilityLabel(state.end == nil ? "Resume":"Pause")
            }
        }.foregroundStyle(white ? Color.black:.white).padding(14)
    }
}
@main struct ResetTimerWidget: Widget {
    let link = URL(string:"resettimer://focus")
    var body:some WidgetConfiguration {
        ActivityConfiguration(for:TimerAttributes.self) { context in
            TimerPanel(context:context,white:true).activityBackgroundTint(.white).widgetURL(link)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.center) {TimerPanel(context:context)}
            } compactLeading: {
                Image(systemName:context.state.end == nil ? "pause.fill":"timer").foregroundStyle(.mint)
            } compactTrailing: {
                ClockLabel(state:context.state).frame(width:60)
            } minimal: {Image(systemName:"timer").foregroundStyle(.mint)}
            .widgetURL(link)
        }
    }
}
