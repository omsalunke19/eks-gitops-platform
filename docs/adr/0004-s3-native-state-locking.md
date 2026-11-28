# ADR 0004: S3-native Terraform state locking

**Status:** accepted

Terraform's S3 backend supports lock files in the state bucket (`use_lockfile = true`), and DynamoDB-based
locking is deprecated.

**Decision:** one versioned, KMS-encrypted, TLS-only S3 bucket holds state for every environment, with native locking.

**Consequences:** one fewer resource to create and pay for; old state versions stay recoverable for 90 days.
