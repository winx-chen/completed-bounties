use anchor_lang::prelude::*;
use anchor_spl::token::{self, Token, TokenAccount, Transfer};
use crate::state::*;
use crate::errors::*;

#[derive(Accounts)]
pub struct WithdrawAll<'info> {
    #[account(mut)]
    pub owner: Signer<'info>,
    #[account{
        mut,
        has_owner = owner,
        constraint = !vault.locked @ VaultError::VaultLocked,
    }]
    pub vault: Account<'info, Vault>,
    // All token accounts owned by the vault will be processed
    // The instruction handles multiple tokens by allowing the transaction to include them
}

pub fn handler<'info>(ctx: Context<'info, WithdrawAll<'info>>) -> Result<()> {
    require!(ctx.accounts.vault.owner == ctx.accounts.owner.key(), VaultError::InvalidOwner);
    
    // This instruction is designed to work with multiple token accounts in the remaining accounts
    // Each remaining account is a TokenAccount owned by the vault
    for remaining in ctx.remaining_accounts.iter() {
        let token_account = TokenAccount::try_from(remaining)?;
        
        // Verify the token account is owned by the vault
        require!(token_account.owner == ctx.accounts.vault.key(), VaultError::InvalidTokenAccount);
        
        // Get the balance
        let amount = token_account.amount;
        if amount > 0 {
            // Transfer all tokens from vault to owner
            let cpi_accounts = Transfer {
                from: remaining.to_account_info(),
                to: ctx.accounts.owner.to_account_info(),
                authority: ctx.accounts.vault.to_account_info(),
            };
            
            let binding = [ctx.accounts.vault.owner];
            let seeds = vault.signing_seeds(&binding);
            
            token::transfer(
                CpiContext::new_with_signer(
                    ctx.accounts.token_program.to_account_info(),
                    cpi_accounts,
                    &[&seeds]
                ),
                amount
            )?;
            
            msg!("Withdrew {} tokens from {}", amount, token_account.mint);
        }
    }
    
    msg!("All tokens withdrawn from vault {}", ctx.accounts.vault.key());
    
    Ok(())
}
