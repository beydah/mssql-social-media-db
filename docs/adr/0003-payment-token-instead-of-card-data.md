# 0003 - Store a payment token, not card data

- **Status:** Accepted
- **Date:** 2026-12-14

## Context

The `AD` table stored `Card_Number` as `int`, `Card_CVC` as `tinyint`,
`Card_Expiration_Date` and `Card_Fullname`. The types cannot hold real values, and keeping
card data in the application database expands PCI scope, requires encryption, key
management, masking and audit controls that this starter kit does not provide.

## Decision

Migration `012_payment_token.sql`:

1. Stops with an error if any card column contains data, so nothing is destroyed silently.
2. Adds `AD.Payment_Token varchar(100) NULL`.
3. Drops the four `Card_*` columns and their defaults.

The application integrates a payment provider, stores only the provider token and never
sends raw card data to SQL Server.

## Consequences

- The database stays out of PCI scope for card data.
- Existing card data, if any, must be migrated to the provider before the migration runs.
  The guard makes that explicit.
- The application must handle token refresh, expiry and provider webhooks.
- Reporting on card brands or last four digits requires fields supplied by the provider,
  not columns in this schema.
