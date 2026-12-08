import SwiftUI

struct SpatialDockView: View {
    @Environment(SpatialState.self) private var spatial

    var body: some View {
        HStack(spacing: 10) {
            ForEach(SpatialAppID.allCases) { app in
                dockButton(app)
            }

            Divider().frame(height: 32)

            Button {
                Haptics.heavy()
                withAnimation(.spring(duration: 0.35)) {
                    spatial.showControlCenter.toggle()
                }
            } label: {
                icon("slider.horizontal.3", highlighted: spatial.showControlCenter, tint: .white)
            }
            .buttonStyle(SpatialPressStyle())
            .accessibilityLabel("Control Center")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .modifier(GlassSurface(cornerRadius: 36))
        .modifier(ParallaxEffect(strength: 0.4))
    }

    private func dockButton(_ app: SpatialAppID) -> some View {
        Button {
            Haptics.tap()
            withAnimation(.spring(duration: 0.4)) { spatial.open(app) }
        } label: {
            VStack(spacing: 4) {
                icon(app.symbol, highlighted: spatial.activeApp == app, tint: app.tint)
                Circle()
                    .fill(.white)
                    .frame(width: 5, height: 5)
                    .opacity(spatial.openWindows.contains(app) ? (spatial.activeApp == app ? 1 : 0.45) : 0)
            }
        }
        .buttonStyle(SpatialPressStyle())
        .accessibilityLabel(app.title)
    }

    private func icon(_ symbol: String, highlighted: Bool, tint: Color) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 20, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 46, height: 46)
            .background(tint.opacity(highlighted ? 0.7 : 0.2), in: Circle())
    }
}
