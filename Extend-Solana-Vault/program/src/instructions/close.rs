use anchor_lang::prelude::*;
use crate::state::*;
use crate::errors::*;

#[derive(Accounts)]
pub struct CloseVault<'info> {
    #[account(mut)]
    pub payer: Signer<'info>,
    #[account{
        mut,
        close = payer,
        has_owner = owner,
        constraint = !vault.locked @ VaultError::VaultLocked,
    }]
    pub vault: Account<'info, Vault>,
    pub owner: Signer<'info>,
    pub system_program: Program<'info, System>,
}

pub fn handler(ctx: Context<CloseVault>) -> Result<()> {
    // Check that the owner is indeed the current owner
    require!(ctx.accounts.vault.owner == ctx.accounts.owner.key(), VaultError::InvalidOwner);
    
    // All funds are already owned by the owner, closing the vault will
    // send any remaining rent back to the payer (owner)
    msg!("Vault {} closed successfully", ctx.accounts.vault.key());
    
    Ok(())
}
