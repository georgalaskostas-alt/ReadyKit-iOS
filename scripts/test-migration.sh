#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
build_dir="$(mktemp -d)"
trap 'rm -rf "$build_dir"' EXIT
# Same module/model identity across separate processes, as with an installed app upgrade.
xcrun swiftc -swift-version 5 -module-name ReadyKitMigrationCheck -D LEGACY_STORE Tests/MigrationChecks.swift Tests/Fixtures/LegacyEmergencyItem.swift -o "$build_dir/seed"
xcrun swiftc -swift-version 5 -module-name ReadyKitMigrationCheck Tests/MigrationChecks.swift ReadyKit/Models/EmergencyItem.swift -o "$build_dir/verify"
"$build_dir/seed" "$build_dir/inventory.store"
"$build_dir/verify" "$build_dir/inventory.store"
"$build_dir/verify" "$build_dir/inventory.store"
