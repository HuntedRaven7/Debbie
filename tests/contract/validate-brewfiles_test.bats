#!/usr/bin/env bats
# Subject removed in Phase 1: Debbie base has no Brewfiles/Flatpak
# preinstalls (issue #5); validator is a stub. Kept as a file so the
# removal is explicit in the PR diff.
@test "stub validator exits cleanly" {
    run bash "${BATS_TEST_DIRNAME}/../../build/validate-brewfiles.sh"
    [ "${status}" -eq 0 ]
}
