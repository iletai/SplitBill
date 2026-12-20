import Foundation

/// Largest-remainder allocation: shares are whole currency units and always sum to the total.
public enum Allocator {
    /// Floors each exact share to the currency unit, then hands the leftover units to the largest
    /// fractional remainders (ties: lowest index). Zero weights never receive anything.
    public static func allocate(_ total: Decimal, weights: [Decimal], currency: Currency) -> [Decimal] {
        allocate(currency.round(total), weights: weights, unit: currency.unit)
    }

    /// Same, in steps of `unit` (e.g. 1.000 VND). `total` should be a whole number of steps; any part below one step is dropped.
    public static func allocate(_ total: Decimal, weights: [Decimal], unit: Decimal) -> [Decimal] {
        let positive = weights.map { max($0, 0) }
        let weightSum = positive.reduce(0, +)
        guard !weights.isEmpty, weightSum > 0 else { return weights.map { _ in 0 } }

        let sign: Decimal = total < 0 ? -1 : 1
        var exactUnits = abs(total) / unit
        var totalUnits = Decimal()
        NSDecimalRound(&totalUnits, &exactUnits, 0, .plain)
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
