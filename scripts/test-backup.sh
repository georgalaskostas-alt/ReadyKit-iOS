#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
build_dir="$(mktemp -d)"
trap 'rm -rf "$build_dir"' EXIT
xcrun swiftc -swift-version 5 Tests/BackupTests.swift ReadyKit/Models/EmergencyItem.swift ReadyKit/Models/HouseholdProfile.swift ReadyKit/Services/InventoryBackup.swift ReadyKit/Services/InventoryBackupStore.swift -o "$build_dir/backup-tests"
"$build_dir/backup-tests"
