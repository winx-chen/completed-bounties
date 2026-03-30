use anchor_lang::prelude::*;
use crate::state::*;
use crate::errors::*;

#[derive(Accounts)]
pub struct SetOwner<'info> {
    #[account{
        mut,
        has_owner = current_owner,
        constraint = !vault.locked @ VaultError::VaultLocked,
    }]
    pub vault: Account<'info, Vault>,
    pub current_owner: Signer<'info>,
    /// The new owner of the vault
    pub new_owner: UncheckedAccount<'info>,
}

pub fn handler(ctx: Context<SetOwner>) -> Result<()> {
    require!(ctx.accounts.vault.owner == ctx.accounts.current_owner.key(), VaultError::InvalidOwner);
    
    // Update the owner
    ctx.accounts.vault.owner = ctx.accounts.new_owner.key();
    
    msg!("Vault ownership transferred from {} to {}", 
        ctx.accounts.current_owner.key(), 
        ctx.accounts.new_owner.key()
    );
    
    Ok(())
}
