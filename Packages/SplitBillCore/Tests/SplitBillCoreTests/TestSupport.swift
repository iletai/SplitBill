import Foundation
@testable import SplitBillCore

/// Decimal from a string literal; never from a Double (binary rounding).
func dec(_ text: String) -> Decimal { Decimal(string: text) ?? 0 }

func sum(_ values: some Collection<Decimal>) -> Decimal { values.reduce(0, +) }

/// Deterministic person ids for readable tests.
func person(_ n: Int) -> UUID { UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", n)) ?? UUID() }

/// Deterministic SplitMix64 so property-style tests are reproducible.
struct SeededRNG: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
