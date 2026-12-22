import SwiftUI
import FamilyControls
import ManagedSettings

struct BlockerButton: View {
    @State private var showing = false
    @Namespace private var glass
    @AppStorage("shieldEnabled") private var enabled = false
    @ObservedObject private var auth = AuthorizationCenter.shared
    var body: some View {
        Button { showing = true } label: {
            Label(enabled && auth.authorizationStatus == .approved ? "Blocking on" : "App blocker",
                  systemImage:enabled && auth.authorizationStatus == .approved ? "lock.shield.fill":"shield")
                .font(.label(14,.bold)).padding(.horizontal,16).frame(minHeight:44).resetGlass()
        }.morphSource("blocker",in:glass).accessibilityIdentifier("appBlocker")
        .sheet(isPresented:$showing) { BlockerPanel().morphSheet("blocker",in:glass) }
    }
}

private struct BlockerPanel:View {
    @ObservedObject private var auth = AuthorizationCenter.shared
    @Environment(\.dismiss) private var dismiss
    @AppStorage("shieldEnabled") private var enabled = false
    @AppStorage("shieldSelection") private var saved = Data()
    @State private var selection = FamilyActivitySelection()
    @State private var picking = false
    @State private var busy = false
    @State private var errorMessage = ""
    private let settings = ManagedSettingsStore(named:.init("ResetBlocker"))
    private var approved:Bool {auth.authorizationStatus == .approved}
    private var empty:Bool {selection.applicationTokens.isEmpty && selection.categoryTokens.isEmpty && selection.webDomainTokens.isEmpty}

    func stop() {
        settings.clearAllSettings()
        enabled = false
    }
    func apply() {
        guard approved, !empty else {stop();return}
        let categories = selection.categoryTokens
        settings.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
        settings.shield.applicationCategories = categories.isEmpty ? nil : .specific(categories)
        settings.shield.webDomains = selection.webDomainTokens.isEmpty ? nil : selection.webDomainTokens
        settings.shield.webDomainCategories = categories.isEmpty ? nil : .specific(categories)
        enabled = true
    }
    var body:some View {
        NavigationStack {
            ScrollView {
                VStack(spacing:20) {
                    Image(systemName:enabled ? "lock.shield.fill":"shield").icon(48).foregroundStyle(Color.violet)
                    Text("App blocker").headline(30)
                    Text("Block selected apps, categories and websites until you turn blocking off here. Ending a timer won’t unblock them.")
                        .foregroundStyle(Color.ash)
                    if approved {
                        Button(empty ? "Choose apps" : "Edit selection") {picking = true}
                            .frame(maxWidth:.infinity,minHeight:50).resetGlass()
                        if !empty {
                            Text("\(selection.applicationTokens.count) apps  ·  \(selection.categoryTokens.count) categories  ·  \(selection.webDomainTokens.count) sites")
                                .font(.label(15,.medium))
                        }
                        if !enabled {
                            Action(title:"Start blocking",enabled:!empty) {apply()}
                        }
                    } else {
                        Text("Allow Screen Time access to choose distractions. Your selection stays on this iPhone.").font(.label(15,.medium))
                        Action(title:"Allow Screen Time",enabled:!busy) {
                            busy = true
                            Task { @MainActor in
                                defer { busy = false }
                                do {
                                    try await auth.requestAuthorization(for:.individual)
                                    if approved {picking = true}
                                } catch {errorMessage = "Screen Time access wasn’t granted. Check Settings → Screen Time on your iPhone."}
                            }
                        }
                    }
                    if enabled {Action(title:"Stop blocking") {stop()}}
                    if !errorMessage.isEmpty {Text(errorMessage).foregroundStyle(Color.ash)}
                }.padding(24).multilineTextAlignment(.center)
            }.background(Color.paper.ignoresSafeArea())
            .toolbar {ToolbarItem(placement:.confirmationAction) {Button("Done"){dismiss()}}}
        }
        .onAppear {
            if let value = try? JSONDecoder().decode(FamilyActivitySelection.self,from:saved) {selection = value}
            if auth.authorizationStatus == .denied {stop(); saved = Data(); selection = FamilyActivitySelection()}
        }
        .familyActivityPicker(isPresented:$picking,selection:$selection)
        .onChange(of:selection) {
            guard approved else {return}
            saved = (try? JSONEncoder().encode(selection)) ?? Data()
            if enabled {apply()}
        }
        .onChange(of:auth.authorizationStatus) {
            if auth.authorizationStatus == .denied {stop(); saved = Data(); selection = FamilyActivitySelection()}
        }
    }
}
