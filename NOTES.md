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
- [x] Sepolia ETH in deployer wallet — funded 2026-11-29 via the pk910 PoW
      faucet (0.0635 ETH claimed to the deployer wallet)
- [x] lREACT via faucet swap — 0.02 ETH → 2 lREACT (tx
      `0x027f82160095b57dcb0d8c56438769408cfd2b55efd0054143dfd552d8e9de42`)
- [x] Deploy vault → watcher → board; `setBoard`; fund both — done 2026-11-29
- [x] Trigger deposits → full origin-event → reactive-tx → callback loop
      verified on-chain twice (0.021 ETH crossing the goal, 0.001 ETH below
      it); deposits withdrawn afterwards — hashes below
- [x] Verify contracts via Sourcify — all three **exact_match**, 2026-11-29
- [ ] Demo video < 3 min recorded
- [x] GitHub account + public repo — https://github.com/kaikaikai123a/savings-guard
- [ ] DoraHacks submission before Dec 5, 2026 20:00 UTC — account exists
      (@bodhiagent); buildathon registration + form still to do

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

## Deployed addresses & tx hashes (2026-11-29)

Deployer: `0x26188466Ee5672D475F76BF943B64a073245bDfb`. Goal: 0.02 ETH.

| Item | Network | Address / Tx |
|---|---|---|
| SavingsVault | Sepolia | `0x995f2D3F799d70a13C3B3c2920C0068415ce17d4` (deploy tx `0x3d2bb4a0619c2d69d68e0ec5df9142631b86eb98c01d2fdd9519e6acab5395e2`) |
| SavingsWatcher | Lasna | `0x96769fC230688022057D403efbC17d0BB322c857` (deploy tx `0x229b8b74ccf03b218d872e1b7b5e5e5065cfedc85d529d652aafec3850836eeb`, funded 1 lREACT) |
| SavingsBoard | Sepolia | `0xa234ac387d0fdf0540e4b1012ac8318222893c14` (deploy tx `0xff53dcf04a8cf08f6b972d6f00d8e9b16e9b988489386ae336406ef9426c66c4`, pre-funded 0.005 ETH) |
| `watcher.setBoard(board)` | Lasna | tx `0x42016eff4348f8154af6e927e76bfe1566b0d3994fd340aff012f6d8f8972159` |
| Faucet swap 0.02 ETH → 2 lREACT | Sepolia | tx `0x027f82160095b57dcb0d8c56438769408cfd2b55efd0054143dfd552d8e9de42` |
| Deposit #1, 0.021 ETH | Sepolia | tx `0xd9cb3ecd367802cf14739edaeedfd43584cdb8486ac5d0d68f124c75f3d84ac1` |
| Reactive tx #1 (`DepositSeen`) | Lasna | tx `0xb26548874e5efc5ba3e97203de3c54e249728bdcde867bff277c2ecd52b10d1d` |
| Callback `recordDeposit` #1 | Sepolia | tx `0xaecfcfcde091b4510a60157c7e6d452cbb1963498d7b7fd12eb92dd295f7c6fd` |
| Callback `recordMilestone` | Sepolia | tx `0xe4a62efc555ea7def91e6bb1e558576879c1a6a0bf3595a08fb8f07a7f4f64db` |
| Deposit #2, 0.001 ETH | Sepolia | tx `0xbfd6402ce0922da6344d59557bc8d38b59e5ef1300d84c6b082feed78518dc99` |
| Reactive tx #2 | Lasna | tx `0xf6689a1b6fbc2faf57e06f062db1ceb9112975edd14d054f12f52a698ef300f2` |
| Callback `recordDeposit` #2 | Sepolia | tx `0xc40f7707495c82292f6b4caa082ba396343126aa71f95ed27bd75f4b02a9bc03` |
| Withdraw 0.022 ETH (funds recovered) | Sepolia | tx `0x701ebf54977fb24bbba4f6dd4da1b5d4fce9b226ffb77f1daf753ea06d3873ef` |

Post-run balances: deployer 0.03795 Sepolia ETH + 0.9687 lREACT; watcher
0.9645 lREACT; board ~0.005 ETH (callback fees). Deployment notes: this
Foundry build dry-runs `forge create` without `--broadcast`, and its
`--constructor-args` parsing misfired for the watcher — the watcher and
board were deployed via `cast send --create <creationCode+abiEncodedArgs>`
instead. `scripts/deploy.sh` amounts were also trimmed to fit the actual
funding (0.02 swap / 0.005 board pre-fund / 0.021 + 0.001 deposits).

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

1. ~~Fund the deployer wallet~~ — done (pk910 PoW faucet, 2026-11-29).
2. ~~Deploy all three contracts, wire `setBoard`~~ — done, see table above.
3. ~~Trigger deposits; collect tx hashes~~ — done (two full loops).
4. ~~Sourcify-verify all three contracts~~ — done, exact_match.
5. ~~Push this repo public~~ — done:
   https://github.com/kaikaikai123a/savings-guard
6. Record the demo video per the outline below (< 3 min).
7. On DoraHacks (@bodhiagent account): register for the Reactive Omni
   Buildathon, pick **Set It and Forget It**, submit repo link + contract
   addresses + tx hashes + video before **Dec 5, 2026 20:00 UTC**.
   (Check the form's required fields early — a previous buildathon form
   hard-required contact fields; confirm what this one demands.)
