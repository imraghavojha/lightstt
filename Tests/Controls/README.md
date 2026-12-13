# Frozen sources for negative controls

These snapshots are Git blobs used by ID in the converter, asset and clipboard tests. A single-branch clone of the candidate therefore retains the original inputs even if the experiment refs disappear. They are never compiled into the app. Keep them byte-for-byte identical. To check the pins, use `git ls-tree HEAD:Tests/Controls`. For the separate comparison against PR 63 use a full fetch of that branch.
