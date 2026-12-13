import Foundation

/// Used for the independently launched reference helper as well as the
/// process-policy regression. Never emit any inherited environment values.
@main enum AllocationCheck {
    static func main() {
        for override in [
            ["MallocLargeCache": "1"], ["MallocLargeCache": "0"], ["MallocSpaceEfficient": "1"],
            ["MallocSpaceEfficient": "0"], ["MallocLargeCache": "1", "MallocSpaceEfficient": "1"],
        ] {
            var values = override
            HelperAllocation.configure(&values)
            precondition(values == override)
        }
        var trial = ["unrelated": "untouched"]
        for _ in 0..<2 { HelperAllocation.configure(&trial) }
        precondition(trial == ["unrelated": "untouched", "MallocLargeCache": "0"])
        var child = ProcessInfo.processInfo.environment
        HelperAllocation.configure(&child)
        print(child["MallocLargeCache"] == "0" ? "uncached" : "inherited")
    }
}
