import AppsFlyerLib
import SwiftUI

private enum SampleTheme {
    static let page = Color(red: 0.961, green: 0.969, blue: 0.980) // #f5f7fa
    static let card = Color.white
    static let raised = Color(red: 0.925, green: 0.937, blue: 0.957) // #eceff4
    static let primary = Color(red: 0.067, green: 0.094, blue: 0.153) // #111827
    static let secondary = Color(red: 0.294, green: 0.333, blue: 0.396) // #4b5565
    static let muted = Color(red: 0.420, green: 0.455, blue: 0.529) // #6b7487
    static let accent = Color(red: 0.114, green: 0.306, blue: 0.847) // #1d4ed8
    static let live = Color(red: 0.086, green: 0.639, blue: 0.290) // #16a34a
    static let hairline = primary.opacity(0.08)
    static let radiusCard: CGFloat = 12
    static let radiusControl: CGFloat = 8
}

struct ContentView: View {
    @ObservedObject private var model = SampleModel.shared
    @State private var eventName = ""
    @State private var propertiesJSON = #"{"foo":"bar","revenue":1.5}"#
    @State private var alertMessage: String?
    @State private var toastMessage: String?

    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    header
                    conversionSection
                    trackSection
                    deeplinkSection
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)
                .padding(.bottom, 40)
            }
            .background(SampleTheme.page.edgesIgnoringSafeArea(.all))

            if let message = toastMessage {
                Text(message)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(SampleTheme.primary.opacity(0.92))
                    .cornerRadius(SampleTheme.radiusControl)
                    .shadow(color: Color.black.opacity(0.16), radius: 12, x: 0, y: 6)
                    .padding(.bottom, 28)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(1)
            }
        }
        .sheet(isPresented: Binding(
            get: { model.deeplinkSheetText != nil },
            set: { if !$0 { model.deeplinkSheetText = nil } }
        )) {
            if let text = model.deeplinkSheetText {
                NavigationView {
                    ScrollView {
                        Text(text)
                            .font(.system(size: 12, weight: .regular, design: .monospaced))
                            .foregroundColor(SampleTheme.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(20)
                    }
                    .background(SampleTheme.page.edgesIgnoringSafeArea(.all))
                    .navigationBarTitle("Deeplink", displayMode: .inline)
                    .navigationBarItems(trailing: Button("Done") {
                        model.deeplinkSheetText = nil
                    })
                }
            }
        }
        .alert(isPresented: Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } }
        )) {
            Alert(title: Text(alertMessage ?? ""), dismissButton: .default(Text("OK")))
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("AF × Segment")
                .font(.system(size: 28, weight: .medium))
                .foregroundColor(SampleTheme.primary)

            Text("Verify AppsFlyer attribution and Segment event bridging")
                .font(.system(size: 14, weight: .regular))
                .foregroundColor(SampleTheme.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                Circle()
                    .fill(SampleTheme.live)
                    .frame(width: 8, height: 8)
                Text("AppsFlyer \(AppsFlyerLib.shared().getSdkVersion())")
                    .font(.system(size: 12, weight: .regular, design: .monospaced))
                    .foregroundColor(SampleTheme.muted)
            }
            .padding(.top, 4)
        }
    }

    private var conversionSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionLabel("Conversion")
            payloadCard(model.conversionText)
            caption("Install conversion from AppsFlyer")
        }
    }

    private var trackSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionLabel("Track")
            VStack(spacing: 0) {
                actionRow(title: "Track purchase", symbol: "cart") {
                    track("Purchase", ["revenue": 9.99, "currency": "USD"])
                }
                rowDivider
                actionRow(title: "Track event", symbol: "bolt") {
                    track("Test Event", [:])
                }
                rowDivider
                fieldRow(title: "Name", text: $eventName, placeholder: "Event name")
                rowDivider
                fieldRow(title: "Properties", text: $propertiesJSON, placeholder: #"{"foo":"bar"}"#)
                rowDivider
                actionRow(title: "Track custom", symbol: "paperplane", filled: true) {
                    trackCustom()
                }
            }
            .background(SampleTheme.card)
            .clipShape(RoundedRectangle(cornerRadius: SampleTheme.radiusCard))
            .overlay(
                RoundedRectangle(cornerRadius: SampleTheme.radiusCard)
                    .stroke(SampleTheme.hairline, lineWidth: 1)
            )
            caption("Events go Segment → AppsFlyer destination")
        }
    }

    private var deeplinkSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionLabel("Deeplink")
            payloadCard(model.deeplinkText)
            caption("Summary stays here; a found link also opens a sheet")
        }
    }

    private func sectionLabel(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 13, weight: .medium))
            .foregroundColor(SampleTheme.secondary)
    }

    private func caption(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .regular))
            .foregroundColor(SampleTheme.muted)
    }

    private func payloadCard(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .regular, design: .monospaced))
            .foregroundColor(SampleTheme.primary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(SampleTheme.card)
            .cornerRadius(SampleTheme.radiusCard)
            .overlay(
                RoundedRectangle(cornerRadius: SampleTheme.radiusCard)
                    .stroke(SampleTheme.hairline, lineWidth: 1)
            )
    }

    private func actionRow(
        title: String,
        symbol: String,
        filled: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundColor(filled ? Color.white : SampleTheme.muted)
                    .frame(width: 18, alignment: .center)
                Text(title)
                    .font(.system(size: 15, weight: filled ? .medium : .regular))
                    .foregroundColor(filled ? Color.white : SampleTheme.primary)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(filled ? SampleTheme.accent : Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func fieldRow(title: String, text: Binding<String>, placeholder: String) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.system(size: 15))
                .foregroundColor(SampleTheme.secondary)
                .frame(width: 84, alignment: .leading)
            TextField(placeholder, text: text)
                .font(.system(size: 15, design: .monospaced))
                .foregroundColor(SampleTheme.primary)
                .autocapitalization(.none)
                .disableAutocorrection(true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(SampleTheme.raised.opacity(0.35))
    }

    private var rowDivider: some View {
        Divider().padding(.leading, 44)
    }

    private func track(_ name: String, _ properties: [String: Any]) {
        guard let analytics = model.analytics else {
            alertMessage = "Analytics not configured. Set AF_DEV_KEY, APPLE_APP_ID, and SEGMENT_WRITE_KEY in scheme env vars."
            return
        }
        analytics.track(name: name, properties: properties)
        let message = "Tracked \(name)"
        withAnimation(.easeOut(duration: 0.2)) { toastMessage = message }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            if toastMessage == message {
                withAnimation(.easeIn(duration: 0.2)) { toastMessage = nil }
            }
        }
    }

    private func trackCustom() {
        let name = eventName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { alertMessage = "Event name is required"; return }
        let raw = propertiesJSON.trimmingCharacters(in: .whitespacesAndNewlines)
        guard raw.isEmpty else {
            guard let data = raw.data(using: .utf8),
                  let dict = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
                alertMessage = "Properties must be a JSON object"
                return
            }
            track(name, dict)
            return
        }
        track(name, [:])
    }
}
