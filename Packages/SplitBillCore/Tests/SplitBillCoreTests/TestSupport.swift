import Foundation
@testable import SplitBillCore

/// Decimal from a string literal; never from a Double (binary rounding).
func dec(_ text: String) -> Decimal { Decimal(string: text) ?? 0 }

func sum(_ values: some Collection<Decimal>) -> Decimal { values.reduce(0, +) }

/// Deterministic person ids for readable tests.
func person(_ n: Int) -> UUID { UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", n)) ?? UUID() }
