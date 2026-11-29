// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import { ISystemContract } from "@reactive/src/interfaces/ISystemContract.sol";
import { IReactive } from "@reactive/src/interfaces/IReactive.sol";
import { AbstractReactive } from "@reactive/src/base/AbstractReactive.sol";

/// @title SavingsWatcher — reactive contract on Reactive Lasna (chain 5318007).
/// @notice Subscribes to `Deposited(address,uint256)` events emitted by
///         SavingsVault on Ethereum Sepolia (chain 11155111). For every
///         deposit it keeps a running per-user total on Lasna and requests a
///         callback to SavingsBoard on Sepolia (`recordDeposit`). The first
///         time a user's total crosses the configured goal it additionally
///         requests a `recordMilestone` callback. All destination state
///         changes happen through real Reactive callback transactions.
contract SavingsWatcher is AbstractReactive {
    uint256 public constant ORIGIN_CHAIN_ID = 11155111; // Ethereum Sepolia
    uint256 public constant DESTINATION_CHAIN_ID = 11155111; // Ethereum Sepolia
    uint256 public constant DEPOSITED_TOPIC_0 = uint256(keccak256("Deposited(address,uint256)"));
    uint64 private constant CALLBACK_GAS_LIMIT = 500_000;

    /// @notice The SavingsVault address watched on the origin chain.
    address public immutable vault;
    /// @notice Cumulative-deposit goal (in wei) that triggers a milestone.
    uint256 public immutable goal;
    /// @notice Deployer; the only account allowed to set the callback board.
    address public immutable owner;

    /// @notice SavingsBoard address on the destination chain (set post-deploy).
    address public board;

    mapping(address => uint256) public totalSaved;
    mapping(address => uint256) public depositCount;
    mapping(address => bool) public milestoneSent;

    event DepositSeen(address indexed user, uint256 amount, uint256 newTotal, uint256 count);
    event MilestoneRequested(address indexed user, uint256 total);
    event BoardSet(address indexed board);

    constructor(address vault_, uint256 goal_) payable {
        require(vault_ != address(0), "zero vault");
        vault = vault_;
        goal = goal_;
        owner = msg.sender;
        SYSTEM.subscribe(
            ORIGIN_CHAIN_ID,
            vault_,
            DEPOSITED_TOPIC_0,
            REACTIVE_IGNORE,
            REACTIVE_IGNORE,
            REACTIVE_IGNORE
        );
    }

    /// @notice Deployment-order step 3: point callbacks at the SavingsBoard
    ///         deployed after this contract (its constructor needs this
    ///         contract's address, so the cycle is broken here).
    function setBoard(address board_) external {
        require(msg.sender == owner, "not owner");
        board = board_;
        emit BoardSet(board_);
    }

    /// @inheritdoc IReactive
    function react(LogRecord calldata log_) external override onlySystem {
        if (log_.topic0 != DEPOSITED_TOPIC_0) {
            return; // Not ours: fall through silently (reverting would still bill us).
        }
        address user = address(uint160(log_.topic1));
        uint256 amount = abi.decode(log_.data, (uint256));

        totalSaved[user] += amount;
        depositCount[user] += 1;
        emit DepositSeen(user, amount, totalSaved[user], depositCount[user]);

        if (board == address(0)) {
            return; // Nowhere to call back yet; totals above still recorded.
        }

        _requestCallback("recordDeposit(address,address,uint256)", user, amount);

        if (!milestoneSent[user] && totalSaved[user] >= goal) {
            milestoneSent[user] = true;
            emit MilestoneRequested(user, totalSaved[user]);
            _requestCallback("recordMilestone(address,address,uint256)", user, totalSaved[user]);
        }
    }

    function _requestCallback(string memory signature_, address user_, uint256 value_) internal {
        // The first payload argument MUST be an address placeholder: the
        // network overwrites its 160 bits with this contract's address so the
        // destination can authenticate the callback sender.
        bytes memory payload = abi.encodeWithSignature(signature_, address(0), user_, value_);
        SYSTEM.requestCallbackV_1_0(
            ISystemContract.CallbackConfiguration_V_1_0({
                chainId: DESTINATION_CHAIN_ID,
                recipient: board,
                gasLimit: CALLBACK_GAS_LIMIT,
                payload: payload
            })
        );
    }

    /// @notice Lets anyone settle this contract's Reactive debt from its own
    ///         balance (e.g. after a top-up), per the official pattern.
    function coverDebt() external {
        _coverDebt();
    }
}
