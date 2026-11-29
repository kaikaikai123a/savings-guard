#!/usr/bin/env bash
# SavingsGuard deployment — run ONLY after the deployer wallet is funded.
#
# Prerequisites:
#   - Sepolia ETH in the deployer wallet (origin/destination chain + faucet swap)
#   - lREACT on Lasna, obtained by sending Sepolia ETH to the Reactive faucet
#     contract (step 0 below)
#   - PRIVATE_KEY in the environment (never commit it)
#
# Usage:  PRIVATE_KEY=0x... ./scripts/deploy.sh
set -euo pipefail
export PATH="$HOME/.foundry/bin:$PATH"

WALLET=0x26188466Ee5672D475F76BF943B64a073245bDfb
SEPOLIA_RPC=https://ethereum-sepolia-rpc.publicnode.com
LASNA_RPC=https://lasna-rpc.rnk.dev/
SEPOLIA_CALLBACK_PROXY=0xAa14d9Cd0f788Ca23d11805986C1d8bd035D23b4
REACTIVE_FAUCET_SEPOLIA=0x9b9BB25f1A81078C544C829c5EB7822d747Cf434
GOAL_WEI=20000000000000000   # 0.02 ETH milestone used for the demo
BOARD_FUND_WEI=10000000000000000  # 0.01 ETH to pre-fund callback fees

echo "== 0. Swap 0.05 Sepolia ETH -> 5 lREACT on Lasna"
cast send $REACTIVE_FAUCET_SEPOLIA --rpc-url $SEPOLIA_RPC --private-key $PRIVATE_KEY \
  "request(address)" $WALLET --value 0.05ether
echo "   lREACT balance: $(cast balance $WALLET --rpc-url $LASNA_RPC)"

echo "== 1. Deploy SavingsVault on Sepolia"
VAULT=$(forge create src/SavingsVault.sol:SavingsVault --rpc-url $SEPOLIA_RPC \
  --private-key $PRIVATE_KEY --json | python3 -c "import json,sys; print(json.load(sys.stdin)['deployedTo'])")
echo "   VAULT=$VAULT"

echo "== 2. Deploy SavingsWatcher on Lasna (funded with 1 lREACT for reactive txs)"
WATCHER=$(forge create src/SavingsWatcher.sol:SavingsWatcher --rpc-url $LASNA_RPC \
  --private-key $PRIVATE_KEY --value 1ether --json \
  --constructor-args $VAULT $GOAL_WEI | python3 -c "import json,sys; print(json.load(sys.stdin)['deployedTo'])")
echo "   WATCHER=$WATCHER"

echo "== 3. Deploy SavingsBoard on Sepolia (pre-funded for callback fees)"
BOARD=$(forge create src/SavingsBoard.sol:SavingsBoard --rpc-url $SEPOLIA_RPC \
  --private-key $PRIVATE_KEY --value $BOARD_FUND_WEI --json \
  --constructor-args $SEPOLIA_CALLBACK_PROXY $WATCHER | python3 -c "import json,sys; print(json.load(sys.stdin)['deployedTo'])")
echo "   BOARD=$BOARD"

echo "== 4. Point the watcher at the board"
cast send $WATCHER --rpc-url $LASNA_RPC --private-key $PRIVATE_KEY "setBoard(address)" $BOARD

cat <<EOF

Deployed:
  SavingsVault   (Sepolia 11155111): $VAULT
  SavingsWatcher (Lasna   5318007 ): $WATCHER
  SavingsBoard   (Sepolia 11155111): $BOARD

Trigger the loop (single deposit crosses the 0.02 ETH goal -> both callbacks):
  cast send $VAULT --rpc-url $SEPOLIA_RPC --private-key \$PRIVATE_KEY "deposit()" --value 0.025ether

Then record, for NOTES.md / the submission:
  - the deposit tx hash (Sepolia)
  - the reactive tx on Lasna (watcher's DepositSeen / CallbackRequest)
  - the callback tx(s) on Sepolia (board's DepositRecorded / MilestoneReached)
EOF
