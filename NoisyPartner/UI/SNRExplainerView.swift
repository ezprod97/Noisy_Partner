import NoisyPartnerKit
import SwiftUI

/// "What's SNR?" sheet, opened from the ⓘ buttons on the summary and the History curve.
struct SNRExplainerView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 14) {
                        PartnerFace(expression: .happy, size: 64)
                        Text("Signal to noise: how much of your session was yours.")
                            .font(.display(20)).foregroundStyle(Palette.text)
                    }
                    ForEach(Array(SNR.explainer.enumerated()), id: \.offset) { _, item in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(item.title).font(.display(17)).foregroundStyle(Palette.lilac)
                            Text(item.body).font(.ui(15)).foregroundStyle(Palette.text).fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .background(Palette.card, in: .rect(cornerRadius: 18))
                    }
                }
                .padding(.horizontal, 24).padding(.bottom, 24)
            }
            .background(Palette.ground.ignoresSafeArea())
            .navigationTitle("What's SNR?")
            .toolbar { Button("Done") { dismiss() } }
        }
        .preferredColorScheme(.dark)
    }
}

/// The small ⓘ that opens the explainer.
struct SNRInfoButton: View {
    @State private var showing = false
    var body: some View {
        Button { showing = true } label: {
            Image(systemName: "info.circle").font(.system(size: 16)).frame(width: 44, height: 44)
        }
        .foregroundStyle(Palette.muted)
        .accessibilityLabel("What's SNR?")
        .sheet(isPresented: $showing) { SNRExplainerView() }
    }
}
