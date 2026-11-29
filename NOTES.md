# NOTES — SavingsGuard (Reactive Omni Buildathon prep)

## Track & idea

**Track: Set It and Forget It** ($2,000 first / $250 runner-up).
Idea: an autonomous savings-goal tracker. Deposits to a Sepolia vault are
watched by a reactive contract on Lasna, which mirrors them onto a public
Sepolia "savings board" via real callback transactions and flags goal
milestones. Chosen because: (1) this track allows any supported chain, so a
single-chain loop (Sepolia → Lasna → Sepolia) minimizes moving parts;
(2) every deposit deterministically produces a real callback transaction —
exactly what the judges score first ("entries without them aren't scored
further"); (3) it is a genuine "leave it running" personal automation, the
track's stated test of usefulness.

## Verified facts (from official sources, 2026-11-24)

- Buildathon: Nov 5 – Dec 5, 2026; **deadline Dec 5, 2026 20:00 UTC**;
  $5,500 total in REACT. Tracks: Every Second Counts $2,000/$250
  (Unichain Sepolia / Base Sepolia origins, Lasna in the middle);
  Set It and Forget It $2,000/$250 (any supported chain, mainnet or Lasna);
  Reactive Meets AI $1,000 (AI must be part of the running system).
- Judging (Reactive team), 1–5 each, equally weighted: **Execution** (real
  reactive txs + callbacks on-chain; none = unscored), **Integration**
  (reactive contract does real work), **Usefulness**, **Craft** (readable
  code, working demo, docs).
- Submission needs: public GitHub repo link, deployed contract addresses,
  tx hashes showing the full origin-event → callback loop, demo video < 3 min.
  Repos must be public/open-source at submission; work must be built during
  the event (prior work only as a dependency).
- Networks: Lasna testnet chain **5318007**, RPC `https://lasna-rpc.rnk.dev/`
  (verified live; the `lasna-omni-rpc.rnk.dev` host did not answer), explorer
  `https://lasna.reactscan.net/`. System contract (both networks):
  `0x8888888888888888888888888888888888888888`.
- Callback proxies (testnet): Ethereum Sepolia (11155111)
  `0xAa14d9Cd0f788Ca23d11805986C1d8bd035D23b4`; Base Sepolia (84532)
  `0x476F44b11F5C942c58f4c8E3d0300E5710743585`; Unichain Sepolia (1301)
  `0x775c9B990ADe401060B78D0e98684eEf8d2466C1`.
- Library: the Omni docs pattern uses **reactive-lib-omni**
  (github.com/Reactive-Network/reactive-lib-omni, `src/base/…`,
  `src/interfaces/…`) — NOT the legacy `reactive-lib` (snake_case LogRecord,
  `Callback` event style). Vendored at `lib/reactive/`, remapped as
  `@reactive/`. Pattern used: subscribe in constructor via
  `SYSTEM.subscribe(...)`; `react(LogRecord calldata)` guarded by
  `onlySystem`; callbacks via `SYSTEM.requestCallbackV_1_0(...)` with the
  first payload argument reserved as an `address` placeholder (network
  overwrites it with the reactive contract's address); destination guarded by
  `onlyServiceProvider` + `onlyCallbackSender(...)`; callbacks are billed to
  the **recipient** in the destination chain's native token, reactive txs are
  billed to the reactive contract in lREACT — fund both, and a contract in
  debt receives nothing.
- lREACT faucet: send Sepolia ETH to `0x9b9BB25f1A81078C544C829c5EB7822d747Cf434`
  (Ethereum Sepolia) or `0x2afaFD298b23b62760711756088F75B7409f5967` (Base
  Sepolia), rate 1 ETH → 100 lREACT, or call `request(address)` with value.
  There is no direct lREACT drip faucet.

## Requirements checklist

- [x] Official buildathon page + Reactive docs read (tracks, judging, pattern)
- [x] Toolchain: Foundry 1.10.0 installed (`~/.foundry/bin`)
- [x] reactive-lib-omni vendored; project scaffolded
- [x] Contracts written: SavingsVault (origin), SavingsWatcher (reactive),
      SavingsBoard (callback)
- [x] `forge build` — **Compiler run successful** (only lint warnings)
- [ ] Sepolia ETH in deployer wallet — **BLOCKED, see below**
- [ ] lREACT via faucet swap — blocked on the above
- [ ] Deploy vault → watcher → board; `setBoard`; fund both
- [ ] Trigger deposit ≥ goal (0.025 ETH vs 0.02 ETH goal) → record deposit tx,
      Lasna reactive tx, and both Sepolia callback tx hashes here
- [ ] Verify contracts via Sourcify (`forge verify-contract --verifier sourcify`)
- [ ] Demo video < 3 min recorded
- [ ] GitHub account + public repo — **blocked on accounts (none exist yet)**
- [ ] DoraHacks account + submission before Dec 5, 2026 20:00 UTC — **blocked
      on accounts**

## Blocker: testnet funding

Deployer wallet `0x26188466Ee5672D475F76BF943B64a073245bDfb` has **0 balance**
on Sepolia, Lasna, and Unichain Sepolia (checked on-chain 2026-11-24).
Everything downstream (lREACT swap, deployments, the trigger deposit) needs
Sepolia ETH first. Funding routes assessed:

- Account/social faucets (Alchemy, Google Cloud, QuickNode, Coinbase/CDP,
  Chainlink wallet-connect, Uniswap's Unichain faucet): all need an email,
  social account, or interactive wallet session — out of scope for this prep.
- **pk910 Sepolia PoW faucet** (sepolia-faucet.pk910.de): the only route that
  needs nothing but the address — but claiming requires running its mining
  protocol (WASM "nickminer" + websocket share submission), and the probe
  calls to start that process did not complete (an approval for them timed
  out), so **no funds were requested or received**. If pursued later: either
  run the official web miner against the address, or implement the client
  from github.com/pk910/PoWFaucet (`faucet-client`, `libs/nickminer_wasm.cjs`).
- Base Sepolia has the same problem (its Reactive faucet contract also needs
  Base Sepolia ETH), so switching origin chains does not remove the blocker.

Estimated need once funded: ~0.09 Sepolia ETH total (0.05 swap → 5 lREACT,
0.01 board pre-fund, 0.025 trigger deposit, rest gas). Deployment is a single
command: `PRIVATE_KEY=… ./scripts/deploy.sh`.

## Deployed addresses & tx hashes

_(none yet — deployment blocked on funding, see above)_

## Demo video outline (< 3 min)

1. (0:00–0:25) Problem + idea: savings goals die because nothing watches
   them; SavingsGuard is a vault that reacts by itself. Show README diagram.
2. (0:25–0:55) The three contracts on the explorers: vault + board on Sepolia
   Etherscan, watcher on Lasna ReactScan; point at the subscription and the
   two authentication guards.
3. (0:55–1:35) Live trigger: `cast send … deposit() --value 0.025ether`.
   Show the deposit tx, then the watcher's reactive tx on Lasna
   (`DepositSeen`, `CallbackRequest`), then the board's callback txs on
   Sepolia (`DepositRecorded`, `MilestoneReached`). Read back
   `totalOf/countOf/milestoneOf` with `cast call`.
4. (1:35–2:20) Second, smaller deposit (below goal): only `recordDeposit`
   fires — the goal logic lives in the reactive contract, not a server.
   Show `withdraw()` returning funds: automation observes, never custodies.
5. (2:20–2:50) Wrap: what runs with nobody online, costs (recipient-pays
   callback billing), and what you'd add next (multi-asset price events,
   Base/Unichain origins).

## Exact remaining steps to a submittable entry

1. Fund the deployer wallet with ≥ ~0.09 Sepolia ETH (PoW faucet above, or
   any faucet the account holder can use).
2. `PRIVATE_KEY=… ./scripts/deploy.sh` — swaps 0.05 ETH → lREACT, deploys
   all three contracts, wires `setBoard`, prints addresses.
3. Trigger one 0.025 ETH deposit; collect the three tx hashes (deposit,
   Lasna reactive tx, Sepolia callback txs) into this file + README.
4. Sourcify-verify all three contracts.
5. Create GitHub account, push this repo public; create DoraHacks account,
   register for the Reactive Omni Buildathon, pick **Set It and Forget It**.
6. Record the demo video per the outline; submit repo link + addresses +
   tx hashes + video on DoraHacks before **Dec 5, 2026 20:00 UTC**.
