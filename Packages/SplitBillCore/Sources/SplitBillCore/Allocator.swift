import Foundation

/// Largest-remainder allocation: shares are whole currency units and always sum to the total.
public enum Allocator {
    /// Floors each exact share to the currency unit, then hands the leftover units to the largest
    /// fractional remainders (ties: lowest index). Zero weights never receive anything.
    public static func allocate(_ total: Decimal, weights: [Decimal], currency: Currency) -> [Decimal] {
        let positive = weights.map { max($0, 0) }
        let weightSum = positive.reduce(0, +)
        guard !weights.isEmpty, weightSum > 0 else { return weights.map { _ in 0 } }

        let sign: Decimal = total < 0 ? -1 : 1
        let unit = currency.unit
        let totalUnits = currency.round(abs(total)) / unit
        var floors: [Decimal] = []
        var remainders: [(index: Int, fraction: Decimal)] = []
        for (index, weight) in positive.enumerated() {
            let exact = totalUnits * weight / weightSum
            var floored = Decimal()
            var input = exact
            NSDecimalRound(&floored, &input, 0, .down)
            floors.append(floored)
            remainders.append((index, exact - floored))
        }
        var leftover = totalUnits - floors.reduce(0, +)
        for entry in remainders.sorted(by: { $0.fraction != $1.fraction ? $0.fraction > $1.fraction : $0.index < $1.index })
        where leftover > 0 && entry.fraction > 0 {
            floors[entry.index] += 1
            leftover -= 1
        }
        return floors.map { $0 * unit * sign }
    }
}
