// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "./interfaces/IAgentWallet.sol";
import "./security/PermissionManager.sol";

/**
 * @title AgentWallet
 * @notice A secure wallet for AI agents to autonomously handle on-chain transactions
 * with built-in security guardrails to prevent misuse.
 */
contract AgentWallet is IAgentWallet, ReentrancyGuard {
    using SafeERC20 for IERC20;

    // Owner of the wallet (human controller)
    address public immutable override owner;
    
    // Permission manager handles all security checks
    PermissionManager public immutable permissionManager;
    
    // Transaction history
    Transaction[] public override transactionHistory;
    
    // Events
    event TransactionExecuted(
        bytes32 indexed txId,
        address indexed token,
        address indexed to,
        uint256 amount,
        uint256 timestamp,
        bool success
    );
    event WalletPaused(address indexed owner);
    event WalletResumed(address indexed owner);
    event LimitsUpdated(
        uint256 dailyLimit,
        uint256 maxPerTx,
        address[] whitelist
    );

    bool public paused;

    modifier whenNotPaused() {
        require(!paused, "Wallet is paused");
        _;
    }

    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner can call this");
        _;
    }

    constructor() {
        owner = msg.sender;
        permissionManager = new PermissionManager(msg.sender);
        paused = false;
        emit LimitsUpdated(
            permissionManager.dailyLimit(),
            permissionManager.maxSingleTransaction(),
            permissionManager.getWhitelist()
        );
    }

    /**
     * @notice Execute a token transfer from the agent wallet
     * @param token ERC20 token address
     * @param to Recipient address
     * @param amount Amount to send (in token decimals)
     * @return success Whether the transaction succeeded
     */
    function executeTransfer(
        address token,
        address to,
        uint256 amount
    ) external override nonReentrant whenNotPaused returns (bool success) {
        // Check permissions through permission manager
        require(
            permissionManager.canExecute(to, amount),
            "Transaction exceeds security limits or not whitelisted"
        );

        // Record the transaction before execution
        bytes32 txId = keccak256(
            abi.encodePacked(block.timestamp, token, to, amount, transactionHistory.length)
        );

        uint256 balanceBefore = IERC20(token).balanceOf(address(this));
        
        // Execute the transfer
        IERC20(token).safeTransfer(to, amount);
        
        uint256 balanceAfter = IERC20(token).balanceOf(address(this));
        success = (balanceAfter == balanceBefore - amount);

        // Record to history
        transactionHistory.push(Transaction({
            txId: txId,
            token: token,
            to: to,
            amount: amount,
            timestamp: block.timestamp,
            success: success
        }));

        // Update daily spent amount
        permissionManager.recordSpending(amount);

        emit TransactionExecuted(txId, token, to, amount, block.timestamp, success);
        return success;
    }

    /**
     * @notice Get the full transaction history length
     */
    function getTransactionCount() external view override returns (uint256) {
        return transactionHistory.length;
    }

    /**
     * @notice Get a transaction by index
     */
    function getTransaction(uint256 index) external view override returns (Transaction memory) {
        return transactionHistory[index];
    }

    /**
     * @notice Query current daily spending
     */
    function getDailySpent() external view override returns (uint256) {
        return permissionManager.getCurrentDailySpent();
    }

    /**
     * @notice Query remaining available spending today
     */
    function getRemainingDailyAllowance() external view override returns (uint256) {
        return permissionManager.getRemainingDailyAllowance();
    }

    /**
     * @notice Check if a transaction would be allowed
     */
    function canExecute(address to, uint256 amount) public view override returns (bool) {
        if (paused) return false;
        return permissionManager.canExecute(to, amount);
    }

    // === Owner only functions ===

    /**
     * @notice Pause the wallet - stops all outgoing transactions
     */
    function pause() external onlyOwner {
        paused = true;
        emit WalletPaused(owner);
    }

    /**
     * @notice Resume the wallet after pause
     */
    function resume() external onlyOwner {
        paused = false;
        emit WalletResumed(owner);
    }

    /**
     * @notice Update daily spending limit
     */
    function setDailyLimit(uint256 _newLimit) external onlyOwner {
        permissionManager.setDailyLimit(_newLimit);
        emit LimitsUpdated(
            permissionManager.dailyLimit(),
            permissionManager.maxSingleTransaction(),
            permissionManager.getWhitelist()
        );
    }

    /**
     * @notice Update maximum allowed per transaction
     */
    function setMaxSingleTransaction(uint256 _newMax) external onlyOwner {
        permissionManager.setMaxSingleTransaction(_newMax);
        emit LimitsUpdated(
            permissionManager.dailyLimit(),
            permissionManager.maxSingleTransaction(),
            permissionManager.getWhitelist()
        );
    }

    /**
     * @notice Add address to whitelist
     */
    function addToWhitelist(address _address) external onlyOwner {
        permissionManager.addToWhitelist(_address);
        emit LimitsUpdated(
            permissionManager.dailyLimit(),
            permissionManager.maxSingleTransaction(),
            permissionManager.getWhitelist()
        );
    }

    /**
     * @notice Remove address from whitelist
     */
    function removeFromWhitelist(address _address) external onlyOwner {
        permissionManager.removeFromWhitelist(_address);
        emit LimitsUpdated(
            permissionManager.dailyLimit(),
            permissionManager.maxSingleTransaction(),
            permissionManager.getWhitelist()
        );
    }

    /**
     * @notice Get current whitelist
     */
    function getWhitelist() external view returns (address[] memory) {
        return permissionManager.getWhitelist();
    }

    /**
     * @notice Allow owner to withdraw any stuck tokens
     */
    function ownerWithdraw(address token, uint256 amount, address to) external onlyOwner {
        IERC20(token).safeTransfer(to, amount);
    }
}
