// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title PermissionManager
 * @notice Manages security permissions and spending limits for the AI Agent Wallet
 * Handles daily limits, per-transaction limits, and address whitelisting.
 */
contract PermissionManager {
    // Owner (wallet controller - human)
    address public immutable owner;

    // Configuration
    uint256 public dailyLimit;        // Maximum allowed per day
    uint256 public maxSingleTransaction; // Maximum allowed per single transaction
    mapping(address => bool) public whitelisted; // Whitelisted recipients
    address[] public whitelist; // Array to keep track of whitelist for enumeration

    // State tracking
    uint256 public currentDay;       // Current day (unix timestamp / 86400)
    uint256 public spentToday;      // Amount spent today

    event WhitelistChanged(address indexed account, bool added);
    event LimitsChanged(uint256 dailyLimit, uint256 maxTx);
    event DailyReset(uint256 newDay, uint256 oldSpent);

    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner");
        _;
    }

    constructor(address _owner) {
        owner = _owner;
        // Default reasonable limits: 100 USDC daily, 10 USDC per tx
        dailyLimit = 100 * 1e6; // assuming USDC 6 decimals
        maxSingleTransaction = 10 * 1e6;
        currentDay = block.timestamp / 86400;
        spentToday = 0;
    }

    /**
     * @notice Check if a transaction is allowed to execute
     * @param to Recipient address
     * @param amount Amount to send
     * @return allowed Whether the transaction is allowed
     */
    function canExecute(address to, uint256 amount) public returns (bool allowed) {
        // Reset daily counter if day changed
        _resetDailyIfNeeded();

        // Check per-transaction maximum
        if (amount > maxSingleTransaction) {
            return false;
        }

        // Check daily limit
        if (spentToday + amount > dailyLimit) {
            return false;
        }

        // Check whitelist - if whitelist is not empty, recipient must be whitelisted
        if (whitelist.length > 0 && !whitelisted[to]) {
            return false;
        }

        return true;
    }

    /**
     * @notice Record that amount was spent
     */
    function recordSpending(uint256 amount) external onlyOwner {
        _resetDailyIfNeeded();
        spentToday += amount;
    }

    /**
     * @notice Get remaining allowance for today
     */
    function getRemainingDailyAllowance() public view returns (uint256) {
        if (spentToday >= dailyLimit) {
            return 0;
        }
        return dailyLimit - spentToday;
    }

    /**
     * @notice Get full whitelist array
     */
    function getWhitelist() public view returns (address[] memory) {
        return whitelist;
    }

    // === Owner configuration ===

    function setDailyLimit(uint256 _newLimit) external onlyOwner {
        dailyLimit = _newLimit;
        emit LimitsChanged(dailyLimit, maxSingleTransaction);
    }

    function setMaxSingleTransaction(uint256 _newMax) external onlyOwner {
        maxSingleTransaction = _newMax;
        emit LimitsChanged(dailyLimit, maxSingleTransaction);
    }

    function addToWhitelist(address _address) external onlyOwner {
        if (!whitelisted[_address]) {
            whitelisted[_address] = true;
            whitelist.push(_address);
            emit WhitelistChanged(_address, true);
        }
    }

    function removeFromWhitelist(address _address) external onlyOwner {
        if (whitelisted[_address]) {
            whitelisted[_address] = false;
            // Remove from array (swap with last element)
            for (uint256 i = 0; i < whitelist.length; i++) {
                if (whitelist[i] == _address) {
                    whitelist[i] = whitelist[whitelist.length - 1];
                    whitelist.pop();
                    break;
                }
            }
            emit WhitelistChanged(_address, false);
        }
    }

    /**
     * @dev Internal: reset daily counter if we're on a new day
     */
    function _resetDailyIfNeeded() internal {
        uint256 today = block.timestamp / 86400;
        if (today != currentDay) {
            uint256 oldSpent = spentToday;
            currentDay = today;
            spentToday = 0;
            emit DailyReset(currentDay, oldSpent);
        }
    }

    function getCurrentDailySpent() public view returns (uint256) {
        return spentToday;
    }
}
