# SavingsGuard — Reactive Omni Buildathon (Track: Set It and Forget It)

**"Set it and forget it" savings automation.** Deposit ETH into a vault on
Ethereum Sepolia; a Reactive contract on Lasna watches every deposit, keeps a
running total, and — through real Reactive **callback transactions** — writes
the deposit into a public on-chain savings board on Sepolia and flags the
moment your savings goal is reached. No bot, no server, no keeper: the
contracts react on their own.

## How it works

```
Ethereum Sepolia (11155111)            Reactive Lasna (5318007)          Ethereum Sepolia (11155111)
┌──────────────────┐   Deposited    ┌─────────────────────┐  callback   ┌──────────────────┐
│  SavingsVault    │ ─────────────▶ │  SavingsWatcher     │ ──────────▶ │  SavingsBoard    │
│  deposit()       │   event        │  react(): totals,   │  tx on      │  recordDeposit() │
│  withdraw()      │                │  goal check         │  Sepolia    │  recordMilestone │
└──────────────────┘                └─────────────────────┘             └──────────────────┘
```

1. **SavingsVault** (origin, Sepolia) — user savings pot. `deposit()` emits
   `Deposited(address indexed user, uint256 amount)`. Users can withdraw their
   own funds at any time; the automation never custodies or moves them.
2. **SavingsWatcher** (Lasna) — extends `AbstractReactive` (reactive-lib-omni).
   Subscribes to the vault's `Deposited` topic in its constructor. `react()`
   decodes each deposit, accumulates per-user totals/counts, and requests
   callbacks via `SYSTEM.requestCallbackV_1_0(...)`:
   - `recordDeposit` for **every** deposit;
   - `recordMilestone` the first time a user's total crosses the goal.
3. **SavingsBoard** (destination, Sepolia) — extends `AbstractCallback`.
   Only the Sepolia callback proxy (`0xAa14d9Cd0f788Ca23d11805986C1d8bd035D23b4`)
   may call it, and only on behalf of SavingsWatcher (both guards from the
   official pattern). It maintains the public ledger: `totalOf`, `countOf`,
   `milestoneOf` per user.

Deployment order (the callback contract needs the reactive contract's
address, the reactive contract needs its recipient set afterwards):
vault → watcher → board → `watcher.setBoard(board)` → fund both → deposit.

## Build & test

```bash
forge build          # solc 0.8.29, reactive-lib-omni vendored under lib/reactive
./scripts/deploy.sh  # full deployment + trigger instructions (needs funding, see NOTES.md)
```

## Status

Contracts compile cleanly against the official `reactive-lib-omni`.
Deployment to Lasna + Sepolia is scripted and one command away; it is
currently blocked only on testnet funding for the deployer wallet
(`0x26188466Ee5672D475F76BF943B64a073245bDfb`, balance 0). See `NOTES.md`
for the checklist, the funding routes, and the demo outline.
