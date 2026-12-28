# AGENTS.md

Working notes for agents in this repository. The plan lives in issues
#4–#13; their Decisions sections are authoritative.

## Gates

- **Conventional Commits** — `<type>[scope]: <description>`.
- **Validate before committing.** `just lint` shellchecks tracked shell
  scripts, `just check` verifies Justfile syntax, `just test-unit` runs
  the bats suite. PR checks: pr-build (image build + SBOM), pr-validation
  (shellcheck/hadolint), unit-tests, validate-justfiles, validate-renovate.
- **Confirm before pushing** — unless the owner has explicitly authorized
  PR-branch pushes for the task at hand. Never merge without owner review.

## Branches and releases

`main` publishes `:testing`; `stable` promotes the exact digest to
`:stable` and never rebuilds. No `:stable-testing` tag. Publishing is
gated behind the `DEBBIE_PUBLISH_ENABLED` repo variable until `base` is
boot-tested and GHCR packages exist (issues #3/#12).

## Pull request comments

One comment per PR event; fold new findings into the existing one. Report
what ran, whether it passed, and what blocked — nothing else.

## Attribution

End every commit with:

    Assisted-by: <Model> via <Tool>

## Ownership

Humans triage and approve. Keep changes to this repository.
