// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

import { IPayable } from "@reactive/src/interfaces/IPayable.sol";
import { AbstractCallback } from "@reactive/src/base/AbstractCallback.sol";

/// @title SavingsBoard — callback contract on Ethereum Sepolia.
/// @notice Receives callbacks from SavingsWatcher (on Reactive Lasna) via the
///         Sepolia callback proxy (`0xAa14d9Cd0f788Ca23d11805986C1d8bd035D23b4`).
///         Maintains the public, on-chain savings ledger: per-user totals,
///         deposit counts, and goal milestones. Every entry on this board was
///         written by a real Reactive callback transaction — nobody can call
///         these methods directly (proxy + sender authentication).
contract SavingsBoard is AbstractCallback {
    event DepositRecorded(address indexed user, uint256 amount, uint256 total, uint256 count);
    event MilestoneReached(address indexed user, uint256 total);

    mapping(address => uint256) public totalOf;
    mapping(address => uint256) public countOf;
    mapping(address => bool) public milestoneOf;

    /// @param callbackProxy_ The Reactive callback proxy on this chain, as an
    ///        IPayable (it is also this contract's payment service provider).
    /// @param callbackSender_ The SavingsWatcher address on Lasna authorized
    ///        to drive callbacks into this contract.
    constructor(IPayable callbackProxy_, address callbackSender_)
        payable
        AbstractCallback(callbackProxy_, callbackSender_)
    {}

    function recordDeposit(address reactive_, address user_, uint256 amount_)
        external
        onlyServiceProvider
        onlyCallbackSender(reactive_)
    {
        totalOf[user_] += amount_;
        countOf[user_] += 1;
        emit DepositRecorded(user_, amount_, totalOf[user_], countOf[user_]);
    }

    function recordMilestone(address reactive_, address user_, uint256 total_)
        external
        onlyServiceProvider
        onlyCallbackSender(reactive_)
    {
        milestoneOf[user_] = true;
        emit MilestoneReached(user_, total_);
    }

    /// @notice Settles outstanding callback debt from this contract's balance.
    function coverDebt() external {
        _coverDebt();
    }
}
