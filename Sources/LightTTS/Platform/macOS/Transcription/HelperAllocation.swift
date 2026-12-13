/// Apple's libmalloc can retain large free blocks for the lifetime of a
/// resident model. Request immediate release only in the inference child.
/// This is a best-effort environment hint. An allocator that ignores it
/// still gets the same inputs, model configuration and residency policy.
enum HelperAllocation {
    static func configure(_ environment: inout [String: String]) {
        guard environment["MallocLargeCache"] == nil, environment["MallocSpaceEfficient"] == nil
        else { return }
        environment["MallocLargeCache"] = "0"
    }
}
