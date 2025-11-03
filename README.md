# Beekeeping-Cooperative

Coordinate urban beekeepers and track pollinator population health across a cooperative network on Stacks.

## Overview

This project contains two Clarity smart contracts:

- hive-registry: Register apiary locations, colony counts, honey production, and health inspections.
- honey-marketplace: Post honey listings, record direct sales, share equipment costs, and publish disease alerts.

No cross-contract calls are used; each contract is independent for simplicity and auditability.

## Design Goals

- Clear, minimal primitives that encode cooperative governance on-chain.
- Explicit data ownership: each principal manages its own entries, with optional steward roles.
- Deterministic validation and tight input constraints for predictable behavior.

## Contract Summaries

### hive-registry

Core features:
- Register and manage hives (geo grid + optional freeform location string).
- Track colony counts and honey production entries by period.
- Record structured health inspections with disease flags and notes.
- Steward role to assist members (opt-in) with updates.

### honey-marketplace

Core features:
- Create and manage honey listings with quantity and unit price.
- Record direct sales and automatically close sold-out listings.
- Track shared equipment cost pools and participant contributions.
- Publish disease alerts scoped by region and severity.

## Development

- Tooling: Clarinet ≥ 3.x
- Project layout:
  - contracts/: Clarity contracts (.clar)
  - tests/: TypeScript unit tests (scaffolded by Clarinet)
  - Clarinet.toml: workspace configuration
  - package.json: test tooling

### Common Commands

- clarinet check — type check all contracts
- clarinet console — interactive dev console
- clarinet test — run TS tests (if any)

## Governance and Roles

- Contract deployer becomes admin; may delegate to other stewards.
- Each principal fully owns the records it created; admins cannot mutate member-owned data without explicit hooks.

## Security Notes

- No secrets on-chain. All tokens/credentials must be handled via GitHub CLI credential store and environment variables.
- No cross-contract calls or traits to reduce complexity and attack surface.
- Robust input validation to prevent malformed state.

## License

MIT