#!/usr/bin/env bats
setup() { REPO_ROOT="$(cd "${BATS_TEST_DIRNAME}/../.." && pwd)"; }
@test "repository gate: only Debian + disabled Gems apt sources ship" {
    grep -q 'unexpected apt source shipped' "${REPO_ROOT}/build/90-cleanup.sh"
    grep -q "grep -q '\^Enabled: no\$' /etc/apt/sources.list.d/gems.sources" \
        "${REPO_ROOT}/build/90-cleanup.sh"
}
