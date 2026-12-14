# Architecture Decision Records

Short records of decisions that shaped the database and its tooling. Each record states
the context, the decision and the consequences. They are immutable: a later decision can
supersede an earlier one, but the old record stays.

| ADR | Title | Status |
| :--- | :--- | :--- |
| [0001](0001-checksum-migration-ledger.md) | Checksum-based migration ledger | Accepted |
| [0002](0002-separate-feature-migrations.md) | Keep feature migrations separate from the base schema | Accepted |
| [0003](0003-payment-token-instead-of-card-data.md) | Store a payment token, not card data | Accepted |

## Adding an ADR

1. Copy the structure of an existing record.
2. Number it with the next four-digit sequence.
3. Set the status to `Proposed`, then `Accepted` or `Rejected` after review.
4. Link it from this table and from the change that depends on it.
