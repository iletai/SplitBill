import SplitBillCore
import SwiftData
import SwiftUI

/// Settle up: a VietQR ticket (amount + note prefilled, generated locally) and Mark as paid.
struct SettleView: View {
    let group: SplitGroup
    let fromUnit: UUID
    let toUnit: UUID
    let amount: Decimal

    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var paid = false
    @State private var rendered: Image?

    private var ledger: GroupLedger { GroupLedger(group: group) }
    private var payeeName: String { ledger.name(ofUnit: toUnit) }
    private var payerName: String { ledger.name(ofUnit: fromUnit) }
    private var note: String { "\(group.name) - \(payerName)" }

    struct Payee {
        let bin: String
        let account: String
        let holder: String
    }

    private var payee: Payee? {
        let members = group.memberList.filter { ($0.household?.id ?? $0.id) == toUnit }
        for member in members {
            if member.isMe, !Profile.bankBIN.isEmpty, !Profile.account.isEmpty {
                return Payee(bin: Profile.bankBIN, account: Profile.account, holder: Profile.holder)
            }
            if !member.bankBIN.isEmpty, !member.bankAccount.isEmpty { return Payee(bin: member.bankBIN, account: member.bankAccount, holder: member.bankHolder) }
        }
        return nil
    }

    private var payload: String? {
        guard group.currency == .vnd, let payee else { return nil }
        return VietQR.payload(bankBIN: payee.bin, account: payee.account, amount: amount, note: note)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                if let payload, let payee {
                    ticket(payload: payload, payee: payee)
                    ShareLink(item: sharedImage(payload: payload, payee: payee), preview: SharePreview(note)) {
                        Label("st.share", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .buttonStyle(.soft)
                } else {
                    noBank
                }
                Button(paid ? "st.paid" : "st.markPaid") { markPaid() }
                    .buttonStyle(.lantern)
                    .disabled(paid)
                    .accessibilityIdentifier("settle.markPaid")
            }
            .padding(Spacing.lg)
        }
        .canvasBackground()
        .navigationTitle("st.to \(payeeName)")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: paid)
    }

    private func ticket(payload: String, payee: Payee) -> some View {
        SettleTicket(payload: payload, amount: amount, currency: group.currency, payeeName: payeeName,
                     bank: VietnameseBank.named(payee.bin)?.name ?? "", holder: payee.holder, note: note, stamped: paid)
            .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
    }

    private var noBank: some View {
        VStack(spacing: Spacing.md) {
            Text("st.noBank.title \(payeeName)").displayFont(.title3).multilineTextAlignment(.center)
            Text("st.noBank.body").foregroundStyle(Color(.inkSecondary)).multilineTextAlignment(.center)
            MoneyText(amount: amount, currency: group.currency, style: .largeTitle, weight: .bold)
            ShareLink(item: "\(note): \(Money.string(amount, group.currency))") {
                Label("st.noBank.cta \(payeeName)", systemImage: "message").frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(.soft)
        }
        .card()
    }

    /// Share card: the ticket rendered to an image so it can go to any chat app.
    private func sharedImage(payload: String, payee: Payee) -> Image {
        let view = SettleTicket(payload: payload, amount: amount, currency: group.currency, payeeName: payeeName,
                                bank: VietnameseBank.named(payee.bin)?.name ?? "", holder: payee.holder, note: note, stamped: false)
            .frame(width: 360).padding()
            .environment(\.colorScheme, .light)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 3
        return renderer.uiImage.map(Image.init(uiImage:)) ?? Image(systemName: "qrcode")
    }

    private func markPaid() {
        let from = group.memberList.first { ($0.household?.id ?? $0.id) == fromUnit && $0.isMe }
            ?? group.memberList.first { ($0.household?.id ?? $0.id) == fromUnit }
        let to = group.memberList.first { ($0.household?.id ?? $0.id) == toUnit }
        guard let from, let to else { return }
        let payment = Payment(from: from.id, to: to.id, amount: amount)
        context.insert(payment)
        payment.group = group
        withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.6)) { paid = true }
    }
}

/// The ticket hangs from a string; Mark as paid presses a chili "Paid" stamp onto it.
struct SettleTicket: View {
    let payload: String
    let amount: Decimal
    let currency: Currency
    let payeeName: String
    let bank: String
    let holder: String
    let note: String
    let stamped: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            Rectangle().fill(Color(.inkMeta)).frame(width: 2, height: 24).accessibilityHidden(true)
            ReceiptSheet {
                VStack(spacing: Spacing.sm) {
                    Text("st.to \(payeeName)").font(.system(.headline, design: .monospaced)).textCase(.uppercase)
                    Text("st.scan").font(.footnote)
                    if let image = QRCode.image(for: payload) {
                        Image(uiImage: image).interpolation(.none).resizable().scaledToFit()
                            .padding(Spacing.sm).background(.white, in: .rect(cornerRadius: 12))
                            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Color(.owe), lineWidth: 4) }
                            .frame(maxWidth: 240)
                            .accessibilityLabel("st.qr.alt \(payeeName)")
                            .onAppear { AnalyticsService.shared.log(.settleQRShown) }
                    }
                    MoneyText(amount: amount, currency: currency, style: .largeTitle, weight: .bold)
                    Text("\(bank) · \(holder)").font(.footnote)
                    Text("st.note \(note)").font(.caption)
                }
                .frame(maxWidth: .infinity)
            }
            .overlay { if stamped { stamp } }
        }
    }

    private var stamp: some View {
        Text("st.paid").textCase(.uppercase)
            .font(.system(.largeTitle, design: .rounded, weight: .heavy))
            .foregroundStyle(Color(.owe))
            .padding(.horizontal, Spacing.lg).padding(.vertical, Spacing.xs)
            .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Color(.owe), lineWidth: 5) }
            .rotationEffect(.degrees(-11))
            .transition(reduceMotion ? .opacity : .scale(scale: 0.7).combined(with: .opacity))
    }
}
