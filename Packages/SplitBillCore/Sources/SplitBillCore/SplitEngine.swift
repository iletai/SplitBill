import Foundation

public typealias PersonID = UUID

public enum SplitMode: String, Codable, Sendable, CaseIterable {
    case equal, items, percent, shares, exact
}

/// A person in a split. `weight` is the household share (couple = 2, child = 0.5).
public struct Participant: Hashable, Sendable, Codable {
    public var id: PersonID
    public var weight: Decimal

    public init(id: PersonID, weight: Decimal = 1) {
        self.id = id
        self.weight = weight
    }
}

/// One receipt line. `price` is the line total; `assignees` maps people to their share count of this item.
public struct ReceiptLine: Hashable, Sendable, Codable, Identifiable {
    public var id: UUID
    public var name: String
    public var quantity: Decimal
    public var price: Decimal
    public var assignees: [PersonID: Decimal]

    public init(id: UUID = UUID(), name: String, quantity: Decimal = 1, price: Decimal, assignees: [PersonID: Decimal] = [:]) {
        self.id = id
        self.name = name
        self.quantity = quantity
        self.price = price
        self.assignees = assignees
    }
}

public enum ChargeKind: String, Codable, Sendable, CaseIterable {
    case tax, service, tip, discount
    /// Delivery / shipping fee: one per order, so split equally by default.
    case shipping
    /// Platform, packaging or small-order fee: one per order, split equally by default.
    case fee

    /// How a charge of this kind is shared when the bill does not say otherwise.
    public var defaultAllocation: ChargeAllocation {
        switch self {
        case .tax, .service, .discount: .proportional
        case .tip, .shipping, .fee: .equal
        }
    }
}

/// Who carries a charge: in proportion to what each person ate (VAT, service, a food discount) or equally per person
/// (delivery fee, platform fee, a delivery discount). Equal still respects household weights.
public enum ChargeAllocation: String, Codable, Sendable, CaseIterable {
    case proportional, equal
}

public enum ChargeValue: Hashable, Sendable, Codable {
    case percent(Decimal)
    case fixed(Decimal)
}

public struct Charge: Hashable, Sendable, Codable {
    public var kind: ChargeKind
    public var value: ChargeValue
    /// nil = the kind's default (older saved expenses have none and keep their proportional split).
    public var allocation: ChargeAllocation?

    public init(kind: ChargeKind, value: ChargeValue, allocation: ChargeAllocation? = nil) {
        self.kind = kind
        self.value = value
        self.allocation = allocation
    }

    public var effectiveAllocation: ChargeAllocation { allocation ?? kind.defaultAllocation }
}

public struct SplitRequest: Sendable {
    /// Expense total for every mode except `.items` (there it is derived from the lines and charges).
    public var total: Decimal
    public var currency: Currency
    public var mode: SplitMode
    public var participants: [Participant]
    /// Per-person input for shares (share count), percent (0-100) and exact (amount).
    public var values: [PersonID: Decimal]
    public var items: [ReceiptLine]
    public var charges: [Charge]
    /// Round each share to this step (e.g. 1.000 VND); nil = the currency unit. The leftover goes to `roundingTarget`.
    public var roundingStep: Decimal?
    /// Who absorbs the rounding leftover (usually whoever paid); nil = the largest remainders, as before.
    public var roundingTarget: PersonID?

    public init(total: Decimal = 0, currency: Currency, mode: SplitMode, participants: [Participant],
                values: [PersonID: Decimal] = [:], items: [ReceiptLine] = [], charges: [Charge] = [],
                roundingStep: Decimal? = nil, roundingTarget: PersonID? = nil) {
        self.total = total
        self.currency = currency
        self.mode = mode
        self.participants = participants
        self.values = values
        self.items = items
        self.charges = charges
        self.roundingStep = roundingStep
        self.roundingTarget = roundingTarget
    }
}

public enum SplitIssue: Hashable, Sendable {
    case noParticipants
    case unassignedItems(count: Int)
    case percentTotal(Decimal)
    case exactRemaining(Decimal)
    case zeroWeights
}

public struct SplitResult: Sendable {
    public var shares: [PersonID: Decimal]
    public var total: Decimal
    /// Part of the total not covered by `shares` yet (unassigned items, exact amounts still missing).
    public var remaining: Decimal
    public var issues: [SplitIssue]
    public var isValid: Bool { issues.isEmpty }
}

public enum SplitEngine {
    public static func compute(_ request: SplitRequest) -> SplitResult {
        // A person listed twice would be keyed twice below (crash) and counted double; the first entry wins.
        var request = request
        var seen = Set<PersonID>()
        request.participants = request.participants.filter { seen.insert($0.id).inserted }
        guard !request.participants.isEmpty else {
            return SplitResult(shares: [:], total: request.total, remaining: request.total, issues: [.noParticipants])
        }
        let result: SplitResult
        switch request.mode {
        case .equal: result = weighted(request, weights: request.participants.map(\.weight))
        case .shares: result = weighted(request, weights: request.participants.map { request.values[$0.id] ?? 0 })
        case .percent: result = percent(request)
        case .exact: return exact(request)
        case .items: result = items(request)
        }
        return rounded(result, request: request)
    }

    /// Rounds every share to `roundingStep` while keeping the sum: everyone but the target is rounded to the nearest step,
    /// the target takes what is left. Without a target the step is spread by largest remainder and the odd units go to the
    /// biggest share. Shares that would turn negative are left exact.
    static func rounded(_ result: SplitResult, request: SplitRequest) -> SplitResult {
        guard let step = request.roundingStep, step > request.currency.unit, !result.shares.isEmpty else { return result }
        let ids = request.participants.map(\.id).filter { result.shares[$0] != nil }
        let distributed = ids.reduce(Decimal(0)) { $0 + (result.shares[$1] ?? 0) }
        var shares = result.shares
        func nearest(_ value: Decimal) -> Decimal {
            var units = value / step
            var whole = Decimal()
            NSDecimalRound(&whole, &units, 0, .plain)
            return whole * step
        }
        if let target = request.roundingTarget, ids.contains(target) {
            var others: Decimal = 0
            for id in ids where id != target {
                let value = nearest(shares[id] ?? 0)
                shares[id] = value
                others += value
            }
            shares[target] = distributed - others
            if (shares[target] ?? 0) < 0 { return result }
        } else {
            var units = distributed / step
            var wholeUnits = Decimal()
            NSDecimalRound(&wholeUnits, &units, 0, .down)
            let steps = Allocator.allocate(wholeUnits * step, weights: ids.map { max(shares[$0] ?? 0, 0) }, unit: step)
            let leftover = distributed - steps.reduce(0, +)
            for (id, value) in zip(ids, steps) { shares[id] = value }
            if let biggest = ids.max(by: { (shares[$0] ?? 0) < (shares[$1] ?? 0) }) { shares[biggest, default: 0] += leftover }
        }
        var copy = result
        copy.shares = shares
        return copy
    }

    private static func weighted(_ request: SplitRequest, weights: [Decimal]) -> SplitResult {
        let amounts = Allocator.allocate(request.total, weights: weights, currency: request.currency)
        let shares = Dictionary(uniqueKeysWithValues: zip(request.participants.map(\.id), amounts))
        let allocated = amounts.reduce(0, +)
        let issues: [SplitIssue] = allocated == request.currency.round(request.total) ? [] : [.zeroWeights]
        return SplitResult(shares: shares, total: request.total, remaining: request.total - allocated, issues: issues)
    }

    private static func percent(_ request: SplitRequest) -> SplitResult {
        let percents = request.participants.map { request.values[$0.id] ?? 0 }
        let totalPercent = percents.reduce(0, +)
        var result = weighted(request, weights: percents)
        if totalPercent != 100 { result.issues = [.percentTotal(totalPercent)] }
        return result
    }

    private static func exact(_ request: SplitRequest) -> SplitResult {
        let shares = Dictionary(uniqueKeysWithValues: request.participants.map {
            ($0.id, request.currency.round(request.values[$0.id] ?? 0))
        })
        let remaining = request.currency.round(request.total) - shares.values.reduce(0, +)
        return SplitResult(shares: shares, total: request.total, remaining: remaining,
                           issues: remaining == 0 ? [] : [.exactRemaining(remaining)])
    }

    /// Items: each line is allocated by its assignee shares. Proportional charges (VAT, service, food discounts) ride on
    /// each person's item subtotal; equal charges (delivery, platform fee, tip, delivery discounts) are split per person
    /// among those who had something. Per-person totals always sum exactly to the bill.
    private static func items(_ request: SplitRequest) -> SplitResult {
        let currency = request.currency
        let subtotal = request.items.reduce(0) { $0 + currency.round($1.price) }
        let grandTotal = subtotal + chargesTotal(request.charges, subtotal: subtotal, currency: currency)
        let equalPart = equalChargesTotal(request.charges, subtotal: subtotal, currency: currency)
        let proportionalTotal = grandTotal - equalPart

        var (personSubtotal, unassigned) = itemSubtotals(request)
        let ids = request.participants.map(\.id)
        var assignedSubtotal = ids.reduce(0) { $0 + (personSubtotal[$1] ?? 0) }
        if assignedSubtotal == 0 {
            // Free items still carry fixed charges (tip, service): split them between whoever is assigned.
            for line in request.items { for id in ids where (line.assignees[id] ?? 0) > 0 { personSubtotal[id] = 1 } }
            assignedSubtotal = ids.reduce(0) { $0 + (personSubtotal[$1] ?? 0) }
        }
        guard assignedSubtotal > 0 else {
            let issues: [SplitIssue] = unassigned > 0 ? [.unassignedItems(count: unassigned)] : []
            return SplitResult(shares: Dictionary(uniqueKeysWithValues: ids.map { ($0, Decimal(0)) }),
                               total: grandTotal, remaining: grandTotal, issues: issues)
        }
        // Charges scale with what is assigned so far, so the live tray stays meaningful while items are missing.
        let fraction = unassigned == 0 ? Decimal(1) : assignedSubtotal / max(subtotal, 1)
        let proportional = unassigned == 0 ? proportionalTotal : currency.round(proportionalTotal * fraction)
        let equal = unassigned == 0 ? equalPart : currency.round(equalPart * fraction)
        let eaters = request.participants.filter { (personSubtotal[$0.id] ?? 0) > 0 }
        let proportionalAmounts = Allocator.allocate(proportional, weights: ids.map { personSubtotal[$0] ?? 0 }, currency: currency)
        let equalAmounts = Allocator.allocate(equal, weights: eaters.map(\.weight), currency: currency)
        var shares = Dictionary(uniqueKeysWithValues: zip(ids, proportionalAmounts))
        for (person, amount) in zip(eaters, equalAmounts) { shares[person.id, default: 0] += amount }
        let distributed = shares.values.reduce(0, +)
        let issues: [SplitIssue] = unassigned > 0 ? [.unassignedItems(count: unassigned)] : []
        return SplitResult(shares: shares, total: grandTotal, remaining: grandTotal - distributed, issues: issues)
    }

    /// Signed sum of the charges shared equally (a delivery discount is negative).
    public static func equalChargesTotal(_ charges: [Charge], subtotal: Decimal, currency: Currency) -> Decimal {
        chargesTotal(charges.filter { $0.effectiveAllocation == .equal }, subtotal: subtotal, currency: currency, clamp: false)
    }

    /// What each person's own items add up to (shared items split by assignee shares) and how many items nobody has.
    private static func itemSubtotals(_ request: SplitRequest) -> (byPerson: [PersonID: Decimal], unassigned: Int) {
        var personSubtotal: [PersonID: Decimal] = [:]
        var unassigned = 0
        for line in request.items {
            let people = request.participants.map(\.id).filter { (line.assignees[$0] ?? 0) > 0 }
            guard !people.isEmpty else { unassigned += 1; continue }
            let parts = Allocator.allocate(line.price, weights: people.map { line.assignees[$0] ?? 0 }, currency: request.currency)
            for (id, part) in zip(people, parts) { personSubtotal[id, default: 0] += part }
        }
        return (personSubtotal, unassigned)
    }

    /// Per-person view of an items split for the breakdown sheet: own items, plus who received the rounding leftover.
    /// A person's charges are `share - items` (the leftover is part of it).
    public struct Breakdown: Sendable {
        public var items: [PersonID: Decimal]
        /// People whose share was rounded up by one unit, in participant order.
        public var roundedUp: [PersonID]
        /// Total of those units (`roundedUp.count` x currency unit).
        public var remainder: Decimal
    }

    public static func breakdown(_ request: SplitRequest) -> Breakdown {
        var request = request
        var seen = Set<PersonID>()
        request.participants = request.participants.filter { seen.insert($0.id).inserted }
        let result = compute(request)
        let ids = request.participants.map(\.id)
        let items = itemSubtotals(request).byPerson
        let weightSum = ids.reduce(0) { $0 + (items[$1] ?? 0) }
        let distributed = result.shares.values.reduce(0, +)
        guard request.mode == .items, weightSum > 0 else { return Breakdown(items: items, roundedUp: [], remainder: 0) }
        let unit = request.currency.unit
        var floorTotal: Decimal = 0
        var roundedUp: [PersonID] = []
        for id in ids {
            var exact = distributed / unit * (items[id] ?? 0) / weightSum
            var floored = Decimal()
            NSDecimalRound(&floored, &exact, 0, .down)
            floorTotal += floored * unit
            if (result.shares[id] ?? 0) > floored * unit { roundedUp.append(id) }
        }
        return Breakdown(items: items, roundedUp: roundedUp, remainder: distributed - floorTotal)
    }

    /// Signed sum of the charges (discount negative). Percent charges apply to the item subtotal.
    /// The sum never goes below `-subtotal`: a discount cannot make the bill negative.
    public static func chargesTotal(_ charges: [Charge], subtotal: Decimal, currency: Currency, clamp: Bool = true) -> Decimal {
        let sum = charges.reduce(Decimal(0)) { running, charge in
            let amount: Decimal
            switch charge.value {
            case .percent(let percent): amount = currency.round(subtotal * percent / 100)
            case .fixed(let fixed): amount = currency.round(fixed)
            }
            return running + (charge.kind == .discount ? -amount : amount)
        }
        return clamp ? max(sum, -max(subtotal, 0)) : sum
    }
}
