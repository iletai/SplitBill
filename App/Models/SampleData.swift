import Foundation
import SplitBillCore
import SwiftData

/// Builds the groups that tests and the UI gallery launch with (`-seedDemo`). Names come from strings.md demo data.
enum SampleData {
    @MainActor
    static func seed(in context: ModelContext) {
        let group = SplitGroup(name: "Lẩu thứ Sáu", emoji: "🍲", coverIndex: 0)
        context.insert(group)
        let names = ["An", "Bình", "Chi", "Dũng", "Em"]
        var members: [Member] = []
        for (index, name) in names.enumerated() {
            let member = Member(name: name, hueIndex: index, isMe: index == 0)
            member.group = group
            if index == 2 { member.bankBIN = "970436"; member.bankAccount = "0123456789"; member.bankHolder = "NGUYEN VAN CHI" }
            members.append(member)
        }
        let household = Household(name: "An & Bình")
        household.group = group
        members[0].household = household
        members[1].household = household

        let expense = Expense(title: "Lẩu thứ Sáu", total: 767_270)
        expense.group = group
        let ids = members.map(\.id)
        let lines = zip(["Lẩu Thái", "Bò nhúng giấm", "Rau thập cẩm", "Bia Sài Gòn x6", "Trà đá x4"],
                        [289_000, 185_000, 65_000, 120_000, 20_000]).map { name, price in
            ReceiptLine(name: name, price: Decimal(price), assignees: Dictionary(uniqueKeysWithValues: ids.map { ($0, Decimal(1)) }))
        }
        let charges = [Charge(kind: .tax, value: .percent(8)), Charge(kind: .service, value: .percent(5))]
        let result = SplitEngine.compute(SplitRequest(currency: .vnd, mode: .items,
                                                      participants: ids.map { Participant(id: $0) }, items: lines, charges: charges))
        expense.modeRaw = SplitMode.items.rawValue
        expense.payload = ExpensePayload(paid: [ids[2]: result.total], shares: result.shares,
                                         participants: ids.map { Participant(id: $0) }, items: lines, charges: charges)
        context.insert(expense)

        let trip = SplitGroup(name: "Đà Lạt 3N2Đ", emoji: "⛰️", coverIndex: 1)
        context.insert(trip)
        for (index, name) in ["An", "Chi", "Dũng"].enumerated() {
            let member = Member(name: name, hueIndex: index == 0 ? 0 : index + 1, isMe: index == 0)
            member.group = trip
        }
    }
}
