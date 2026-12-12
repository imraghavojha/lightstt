#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
src=Sources/LightTTSCore/LocalModelAssets.swift
git show "c2e80105e779dd8b9d4fb93fc9d7f8f4468a8f80:$src" | sed 's/enum LocalModelAssets/enum OriginalAssets/' > "$tmp/old.swift"
sed '/^        return root.withUnsafeFileSystemRepresentation/,$d' "$src" | sed 's/enum LocalModelAssets/enum NameAssets/' > "$tmp/names.swift"
cat >> "$tmp/names.swift" <<'SWIFT'
        return paths.allSatisfy { file(root.appendingPathComponent($0, isDirectory: false)) }
    }
}
SWIFT
swiftc -O -parse-as-library "$src" "$tmp/old.swift" "$tmp/names.swift" scripts/lab/AssetCost.swift -o "$tmp/run"
"$tmp/run"
