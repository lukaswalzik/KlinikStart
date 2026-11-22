#!/usr/bin/env bash
set -euo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
test_dir="$(mktemp -d)"
trap 'rm -rf "$test_dir"' EXIT

swiftc "$root"/Core/*.swift "$root/Tests/main.swift" -o "$test_dir/check-core"
"$test_dir/check-core" "$root/Content" "$root/Lerninhalte-Assistenzarzt.json"
