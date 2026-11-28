# ADR 0003: Pin every GitHub Action to a commit SHA

**Status:** accepted

In March 2026 attackers force-pushed malicious code to 75 of 76 version tags of `aquasecurity/trivy-action`.
Workflows that referenced a tag ran credential-stealing code; workflows pinned to a commit SHA did not.

**Decision:** every third-party action is referenced by full commit SHA with the version in a comment.
Dependabot proposes updates as pull requests, which run through CI before merging.

**Consequences:** a moved tag cannot change what runs in CI; updates are explicit and reviewable.
