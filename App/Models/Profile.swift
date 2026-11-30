import Foundation
import SplitBillCore

/// The user's own name and bank account (VietQR payee when others pay "me"). Stored on device only.
enum Profile {
    static let nameKey = "profile.name"
    static let bankBINKey = "profile.bankBIN"
    static let accountKey = "profile.account"
    static let holderKey = "profile.holder"

    static var bankBIN: String { UserDefaults.standard.string(forKey: bankBINKey) ?? "" }
    static var account: String { UserDefaults.standard.string(forKey: accountKey) ?? "" }
    static var holder: String { UserDefaults.standard.string(forKey: holderKey) ?? "" }
}
