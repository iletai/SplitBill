import SplitBillCore
import SwiftUI

/// Name and bank account used as the VietQR payee when friends pay "me".
struct ProfileSection: View {
    @AppStorage(Profile.nameKey) private var name = ""
    @AppStorage(Profile.bankBINKey) private var bankBIN = ""
    @AppStorage(Profile.accountKey) private var account = ""
    @AppStorage(Profile.holderKey) private var holder = ""

    var body: some View {
        Section {
            TextField("set.profile.name", text: $name).frame(minHeight: 44).accessibilityIdentifier("profile.name")
            Picker("set.bank", selection: $bankBIN) {
                Text("set.profile.empty").tag("")
                ForEach(VietnameseBank.all) { Text($0.name).tag($0.bin) }
            }
            .frame(minHeight: 44)
            TextField("set.profile.account", text: $account).keyboardType(.numberPad).frame(minHeight: 44)
            TextField("set.profile.holder", text: $holder).textInputAutocapitalization(.characters).frame(minHeight: 44)
        } header: {
            Text("set.profile")
        }
    }
}
