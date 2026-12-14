# 0002 - Keep feature migrations separate from the base schema

- **Status:** Accepted
- **Date:** 2026-12-14

## Context

The base schema was extracted from the original `.bak` files and should stay a faithful,
reviewable copy of what the product shipped. New features (bookmarks, stories, polls,
mentions, media variants) arrived later. Folding them into `01_schema.sql` would make the
base file diverge from the backup and make the history of each feature invisible.

## Decision

Keep `database/schema/` as the base schema and add every feature in
`database/migrations/NNN_*.sql`. New installs run the base first, then all migrations. A
restored backup can be upgraded by running the same migration sequence.

## Consequences

- The base schema and the backup remain comparable.
- Each feature is a small, reviewable diff with its own indexes and constraints.
- A fresh install runs 14 files instead of one, which costs a few seconds.
- The docs must distinguish "base schema" from "after migrations". The reference and ERD
  are generated after the full sequence.
- The migration sequence must stay idempotent because it runs on both fresh and upgraded
  databases.
