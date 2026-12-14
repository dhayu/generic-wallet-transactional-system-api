# Generic Wallet Transactional System API

**Ruby on Rails Developer — Technical Assessment**  
**Candidate:** Eko Dayu Prasetyo

## Overview

This repository contains my technical assessment for the Ruby on Rails Developer position. It presents a proposed architecture and technical design for a reusable wallet transactional system supporting different wallet owners, including users, teams, stocks, and other domain entities.

## Scope of the assessment

The accompanying assessment document covers:

- Polymorphic associations for generic wallet ownership.
- Single Table Inheritance (STI) for deposit, withdrawal, and transfer transaction types.
- Wallet balance calculation from transaction records (ledger-based source of truth).
- Service objects for money operations.
- Database transactions and row-level locking for transactional consistency.
- Custom session-based authentication without an external authentication gem.
- A standalone `LatestStockPrice` Ruby library design for the requested stock-price API endpoints.
- Suggested API endpoints and a testing strategy.

## Document

See [`docs/Wallet_Assessment_Eko_Dayu_Prasetyo.pdf`](docs/Wallet_Assessment_Eko_Dayu_Prasetyo.pdf) for the complete technical assessment.

## Important note

This repository contains the **technical design/assessment document only**. It does not claim to contain a runnable Ruby on Rails application or a completed implementation of the proposed components.

## Author

**Eko Dayu Prasetyo**  
GitHub: [@dhayu](https://github.com/dhayu)
