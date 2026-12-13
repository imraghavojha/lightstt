#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
src=Sources/LightTTSCore/LocalModelAssets.swift
git cat-file blob 60ba6da40678ddc7c4980e8026f659b5209277ca | sed 's/enum LocalModelAssets/enum OriginalAssets/' > "$tmp/old.swift"
sed '/^        return root.withUnsafeFileSystemRepresentation/,$d' "$src" | sed 's/enum LocalModelAssets/enum NameAssets/' > "$tmp/names.swift"
cat >> "$tmp/names.swift" <<'SWIFT'
        return paths.allSatisfy { file(root.appendingPathComponent($0, isDirectory: false)) }
    }
}
SWIFT
swiftc -O -parse-as-library "$src" "$tmp/old.swift" "$tmp/names.swift" scripts/lab/AssetCost.swift -o "$tmp/run"
"$tmp/run"
