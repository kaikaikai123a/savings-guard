// SPDX-License-Identifier: MIT
pragma solidity ^0.8.29;

/// @title SavingsVault — origin contract on Ethereum Sepolia.
/// @notice A minimal "set it and forget it" savings pot. Every deposit emits
///         `Deposited`, which a Reactive contract on Lasna watches. Users can
///         always withdraw their own balance; the automation layer only
///         observes and reacts, it never touches user funds.
contract SavingsVault {
    event Deposited(address indexed user, uint256 amount);
    event Withdrawn(address indexed user, uint256 amount);

    mapping(address => uint256) public balanceOf;

    function deposit() external payable {
        require(msg.value > 0, "zero deposit");
        balanceOf[msg.sender] += msg.value;
        emit Deposited(msg.sender, msg.value);
    }

    function withdraw(uint256 amount_) external {
        require(balanceOf[msg.sender] >= amount_, "insufficient balance");
        balanceOf[msg.sender] -= amount_;
        (bool ok_, ) = msg.sender.call{value: amount_}("");
        require(ok_, "transfer failed");
        emit Withdrawn(msg.sender, amount_);
    }

    /// @notice Total ETH currently held for `user_` (same as balanceOf, kept
    ///         as a named getter for the demo script).
    function savingsOf(address user_) external view returns (uint256) {
        return balanceOf[user_];
    }
}
