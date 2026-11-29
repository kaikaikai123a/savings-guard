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

## Deployment (live on testnets, 2026-11-29)

| Contract | Network | Address |
|---|---|---|
| SavingsVault | Ethereum Sepolia (11155111) | `0x995f2D3F799d70a13C3B3c2920C0068415ce17d4` |
| SavingsWatcher | Reactive Lasna (5318007) | `0x96769fC230688022057D403efbC17d0BB322c857` |
| SavingsBoard | Ethereum Sepolia (11155111) | `0xa234ac387d0fdf0540e4b1012ac8318222893C14` |

All three contracts are Sourcify-verified (exact match). Goal: 0.02 ETH.
The watcher is funded with ~0.96 lREACT and the board with ~0.005 ETH for
callback fees, so the loop keeps running unattended.

### Proof of the full loop (origin event → reactive tx → callbacks)

Deposit #1 — 0.021 ETH (crosses the goal, both callbacks fire):

- Deposit (Sepolia): `0xd9cb3ecd367802cf14739edaeedfd43584cdb8486ac5d0d68f124c75f3d84ac1`
- Reactive tx (Lasna, `DepositSeen` + callback requests): `0xb26548874e5efc5ba3e97203de3c54e249728bdcde867bff277c2ecd52b10d1d`
- Callback `recordDeposit` (Sepolia): `0xaecfcfcde091b4510a60157c7e6d452cbb1963498d7b7fd12eb92dd295f7c6fd`
- Callback `recordMilestone` (Sepolia): `0xe4a62efc555ea7def91e6bb1e558576879c1a6a0bf3595a08fb8f07a7f4f64db`

Deposit #2 — 0.001 ETH (below goal, only `recordDeposit` fires):

- Deposit (Sepolia): `0xbfd6402ce0922da6344d59557bc8d38b59e5ef1300d84c6b082feed78518dc99`
- Reactive tx (Lasna): `0xf6689a1b6fbc2faf57e06f062db1ceb9112975edd14d054f12f52a698ef300f2`
- Callback `recordDeposit` (Sepolia): `0xc40f7707495c82292f6b4caa082ba396343126aa71f95ed27bd75f4b02a9bc03`

After the demo the deposits were withdrawn in full
(`0x701ebf54977fb24bbba4f6dd4da1b5d4fce9b226ffb77f1daf753ea06d3873ef`) —
the automation observes funds, it never custodies them. Board state after
both deposits: `totalOf = 0.022 ETH`, `countOf = 2`, `milestoneOf = true`.

## Status

Deployed and verified end-to-end on Sepolia + Lasna (see above). Remaining
for the buildathon submission: demo video (< 3 min) and the DoraHacks
submission form. See `NOTES.md` for the full checklist.
