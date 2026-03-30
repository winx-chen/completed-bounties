// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title IAgentWallet
 * @notice Interface for the AI Agent Wallet contract
 */
interface IAgentWallet {
    /**
     * @notice Transaction structure stored in history
     */
    struct Transaction {
        bytes32 txId;
        address token;
        address to;
        uint256 amount;
        uint256 timestamp;
        bool success;
    }

    /**
     * @return owner of the wallet
     */
    function owner() external view returns (address);

    /**
     * @return permission manager contract
     */
    function permissionManager() external view returns (address);

    /**
     * @notice Execute a token transfer
     * @param token ERC20 token address
     * @param to Recipient
     * @param amount Amount to send
     * @return success Whether it succeeded
     */
    function executeTransfer(
        address token,
        address to,
        uint256 amount
    ) external returns (bool success);

    /**
     * @return number of transactions in history
     */
    function getTransactionCount() external view returns (uint256);

    /**
     * @return transaction at index
     */
    function getTransaction(uint256 index) external view returns (Transaction memory);

    /**
     * @return current amount spent today
     */
    function getDailySpent() external view returns (uint256);

    /**
     * @return remaining allowance for today
     */
    function getRemainingDailyAllowance() external view returns (uint256);

    /**
     * @param to Recipient address
     * @param amount Amount to check
     * @return whether transaction is allowed
     */
    function canExecute(address to, uint256 amount) external view returns (bool);
}
