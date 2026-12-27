import SwiftUI

/// The list of activity types; a new type is one more case in `ActivityKind`.
struct StartSheet: View {
    @EnvironmentObject private var ble: BLEManager
    let choose: (ActivityKind) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Start activity").font(.system(size: 22, weight: .bold))
            if !ble.isLive {
                Text("The strap is not connected. Heart rate is recorded once it connects.")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.lowBattery)
            }
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(ActivityKind.allCases) { kind in
                        Button {
                            choose(kind)
                        } label: {
                            HStack(spacing: 14) {
                                ActivityIcon(kind: kind, size: 44)
                                Text(kind.title).font(.system(size: 17, weight: .medium))
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Theme.muted)
                            }
                            .padding(.vertical, 10)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if kind != ActivityKind.allCases.last {
                            Rectangle().fill(Theme.divider).frame(height: 1).padding(.leading, 58)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 22)
        .padding(.top, 26)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .foregroundStyle(Theme.paper)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Theme.sheet)
        .preferredColorScheme(.dark)
    }
}
