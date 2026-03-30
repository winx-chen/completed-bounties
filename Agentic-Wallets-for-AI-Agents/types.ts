/**
 * Type definitions for the Agent Wallet SDK
 */

export interface Transaction {
  txId: string;
  token: string;
  to: string;
  amount: number;
  timestamp: number;
  success: boolean;
}

export interface AgentWalletConfig {
  /** Daily spending limit in token minimal units */
  dailyLimit: number;
  /** Maximum single transaction in token minimal units */
  maxPerTransaction: number;
  /** Optional list of whitelisted recipient addresses */
  whitelist?: string[];
}

export interface PermissionCheckResult {
  allowed: boolean;
  reason?: string;
}
