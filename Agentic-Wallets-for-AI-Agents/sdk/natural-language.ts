/**
 * Natural Language query interface for AI Agents
 * Allows AI to query wallet state using natural language
 */

import { Interface } from "ethers";
import { AgentWallet, Transaction, IAgentWallet } from "../types";

/**
 * Format wallet balance for AI consumption
 * @param balance Raw balance (in token minimal units)
 * @param decimals Token decimals
 * @param symbol Token symbol
 * @returns Natural language string describing balance
 */
export function formatBalanceForAI(
  balance: bigint,
  decimals: number = 6,
  symbol: string = "USDC"
): string {
  const normalized = Number(balance) / (10 ** decimals);
  if (balance === 0n) {
    return `Your wallet currently has 0 ${symbol}`;
  }
  return `Your wallet currently has ${normalized.toFixed(2)} ${symbol}`;
}

/**
 * Format transaction history for AI consumption
 * @param transactions Array of transactions from contract
 * @returns Natural language formatted transaction history
 */
export function formatTransactionHistoryForAI(
  transactions: Transaction[]
): string {
  if (transactions.length === 0) {
    return "No transactions have been executed yet.";
  }

  let result = `There have been ${transactions.length} transactions:\n\n`;
  
  transactions.forEach((tx, index) => {
    const date = new Date(Number(tx.timestamp) * 1000).toLocaleString();
    const status = tx.success ? "successful" : "failed";
    result += `${index + 1}. ${date}: ${status} transfer of ${tx.amount} tokens to ${tx.to}\n`;
  });

  return result;
}

/**
 * Parse natural language query about wallet state
 * Supports common queries like:
 * - "What's my balance?"
 * - "How much have I spent today?"
 * - "Show me recent transactions"
 * - "Am I allowed to send X to address Y?"
 */
export function parseNaturalLanguageQuery(
  query: string
): { type: string; params: Record<string, any> } {
  const lowerQuery = query.toLowerCase();

  // Balance query
  if (lowerQuery.includes("balance") || lowerQuery.includes("how much")) {
    const tokenMatch = lowerQuery.match(/(\w+)/);
    return {
      type: "balance",
      params: {
        token: tokenMatch ? tokenMatch[1] : "USDC"
      }
    };
  }

  // Daily spending / remaining
  if (lowerQuery.includes("daily") || lowerQuery.includes("today") || lowerQuery.includes("spent")) {
    return { type: "daily-spent", params: {} };
  }

  // Transaction history
  if (lowerQuery.includes("transaction") || lowerQuery.includes("history") || lowerQuery.includes("recent")) {
    return { type: "transaction-history", params: {} };
  }

  // Allowance check
  if (lowerQuery.includes("allow") || lowerQuery.includes("can i send") || lowerQuery.includes("allowed")) {
    const amountMatch = lowerQuery.match(/(\d+)/);
    const addressMatch = lowerQuery.match(/(0x[a-fA-F0-9]{40})/);
    return {
      type: "check-allowance",
      params: {
        amount: amountMatch ? Number(amountMatch[1]) : 0,
        address: addressMatch ? addressMatch[1] : null
      }
    };
  }

  // Default: unrecognized query
  return {
    type: "unknown",
    params: { original: query }
  };
}

/**
 * Generate a natural language response based on query result
 */
export function generateResponse(
  queryType: string,
  result: any
): string {
  switch (queryType) {
    case "balance":
      return result.formatted;
    case "daily-spent":
      return `You have spent ${result.spent} today. Remaining allowance is ${result.remaining}.`;
    case "transaction-history":
      return result.formatted;
    case "check-allowance":
      return result.allowed 
        ? "Yes, this transaction is allowed under current limits."
        : "No, this transaction exceeds current security limits.";
    default:
      return "I didn't understand that query. You can ask about balance, daily spending, transaction history, or check if a transaction is allowed.";
  }
}
