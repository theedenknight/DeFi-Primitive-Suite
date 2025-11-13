# Cryptoeconomic Primitive Library

A comprehensive Clarity smart contract library providing reusable cryptoeconomic building blocks for decentralized applications on the Stacks blockchain.

## Overview

This contract implements a collection of battle-tested primitives that can be composed to build complex cryptoeconomic systems. It provides infrastructure for staking, time-locks, bonding curves, slashing, governance, fee distribution, and more.

## Features

### Staking System
- Time-locked staking with configurable periods
- Automatic reward calculations based on stake duration
- Customizable reward multipliers
- Minimum stake requirements and maximum lock periods

### Time-Lock Mechanism
- Create multiple time-locked positions per user
- Automated unlock based on block height
- Secure release mechanism preventing double-spending

### Bonding Curve
- Linear bonding curve implementation for price discovery
- Configurable slope and intercept parameters
- Buy and sell functionality with automatic pricing
- Position tracking with entry price calculation

### Slashing Framework
- Owner-controlled slashing with percentage-based penalties
- Comprehensive slash record keeping
- Reason tracking for transparency
- Maximum slash percentage protections

### Governance System
- Proposal creation with title and voting period
- Stake-weighted voting mechanism
- Vote tracking to prevent double-voting
- Execution status monitoring

### Fee Distribution
- Accumulated fee balances per recipient
- Claim-based distribution model
- Owner-controlled fee allocation

### Reward Multipliers
- Customizable per-staker multiplier system
- Precision-based calculations
- Bounded multiplier ranges for safety

### Cooldown Management
- Action-specific cooldown periods
- Configurable duration per action type
- Automatic expiration checking

## Constants

```clarity
MAX-UINT: u340282366920938463463374607431768211455
PRECISION: u1000000
BLOCKS-PER-YEAR: u52560
MAX-LOCK-PERIOD: u52560
MIN-STAKE-AMOUNT: u1000000
MAX-SLASH-PERCENTAGE: u100
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-INVALID-AMOUNT | Amount is invalid or zero |
| u102 | ERR-INSUFFICIENT-BALANCE | Insufficient balance for operation |
| u103 | ERR-ALREADY-EXISTS | Resource already exists |
| u104 | ERR-NOT-FOUND | Resource not found |
| u105 | ERR-INVALID-PERIOD | Invalid time period |
| u106 | ERR-LOCK-ACTIVE | Lock period still active |
| u107 | ERR-LOCK-EXPIRED | Lock has expired |
| u108 | ERR-SLASHING-FAILED | Slashing operation failed |
| u109 | ERR-INVALID-RATE | Invalid rate parameter |
| u110 | ERR-ZERO-ADDRESS | Invalid zero address |
| u111 | ERR-INVALID-TIMESTAMP | Invalid timestamp |
| u112 | ERR-CALCULATION-OVERFLOW | Calculation overflow |
| u113 | ERR-INVALID-PARAMETER | Invalid parameter value |
| u114 | ERR-COOLDOWN-ACTIVE | Cooldown period active |
| u115 | ERR-INVALID-CURVE | Invalid bonding curve |
| u116 | ERR-INVALID-STRING | Invalid string input |

## Public Functions

### Staking Functions

#### stake
Stakes tokens with a specified lock period.

```clarity
(stake (amount uint) (lock-period uint))
```

Parameters:
- amount: Amount to stake (must be >= MIN-STAKE-AMOUNT)
- lock-period: Number of blocks to lock (must be > 0 and <= MAX-LOCK-PERIOD)

Returns: (ok true) on success

#### unstake
Unstakes tokens after the lock period expires.

```clarity
(unstake)
```

Returns: (ok amount) with the unstaked amount

#### claim-staking-rewards
Claims accumulated staking rewards.

```clarity
(claim-staking-rewards)
```

Returns: (ok rewards) with the claimed reward amount

### Time-Lock Functions

#### create-time-lock
Creates a new time-locked position.

```clarity
(create-time-lock (amount uint) (unlock-block uint))
```

Parameters:
- amount: Amount to lock
- unlock-block: Block height when funds can be released

Returns: (ok lock-id) with the new lock identifier

#### release-time-lock
Releases a time-locked position after expiration.

```clarity
(release-time-lock (lock-id uint))
```

Parameters:
- lock-id: Identifier of the lock to release

Returns: (ok amount) with the released amount

### Bonding Curve Functions

#### buy-from-bonding-curve
Purchases tokens from the bonding curve.

```clarity
(buy-from-bonding-curve (amount uint))
```

Parameters:
- amount: Number of tokens to purchase

Returns: (ok amount) with tokens acquired

#### sell-to-bonding-curve
Sells tokens back to the bonding curve.

```clarity
(sell-to-bonding-curve (amount uint))
```

Parameters:
- amount: Number of tokens to sell

Returns: (ok proceeds) with STX received

### Slashing Functions

#### slash-stake
Slashes a portion of a staker's position (owner only).

```clarity
(slash-stake (staker principal) (percentage uint) (reason (string-ascii 256)))
```

Parameters:
- staker: Address of the staker to slash
- percentage: Percentage to slash (1-100)
- reason: Reason for slashing

Returns: (ok slash-amount) with the amount slashed

### Governance Functions

#### create-proposal
Creates a new governance proposal.

```clarity
(create-proposal (title (string-ascii 256)) (voting-period uint))
```

Parameters:
- title: Proposal title
- voting-period: Number of blocks for voting

Returns: (ok proposal-id) with the new proposal identifier

#### vote-on-proposal
Casts a vote on a proposal using staked tokens as voting power.

```clarity
(vote-on-proposal (proposal-id uint) (vote-for bool))
```

Parameters:
- proposal-id: Identifier of the proposal
- vote-for: true to vote for, false to vote against

Returns: (ok true) on success

### Fee Distribution Functions

#### distribute-fee
Distributes fees to a recipient (owner only).

```clarity
(distribute-fee (recipient principal) (amount uint))
```

Parameters:
- recipient: Address to receive fees
- amount: Amount to distribute

Returns: (ok true) on success

#### claim-fees
Claims accumulated fees.

```clarity
(claim-fees)
```

Returns: (ok amount) with fees claimed

### Reward Multiplier Functions

#### set-reward-multiplier
Sets a reward multiplier for a staker (owner only).

```clarity
(set-reward-multiplier (staker principal) (multiplier uint))
```

Parameters:
- staker: Address of the staker
- multiplier: Multiplier value (scaled by PRECISION, max 10x)

Returns: (ok true) on success

### Cooldown Functions

#### set-cooldown
Sets a cooldown period for an action.

```clarity
(set-cooldown (action (string-ascii 64)) (duration uint))
```

Parameters:
- action: Action identifier
- duration: Cooldown duration in blocks

Returns: (ok end-block) with the cooldown end block

### Admin Functions

#### set-bonding-curve-parameters
Updates bonding curve parameters (owner only).

```clarity
(set-bonding-curve-parameters (slope uint) (intercept uint))
```

Parameters:
- slope: New slope value
- intercept: New intercept value

Returns: (ok true) on success

#### toggle-contract-pause
Pauses or unpauses the contract (owner only).

```clarity
(toggle-contract-pause)
```

Returns: (ok paused-status) with the new pause state

#### emergency-withdraw
Emergency withdrawal of contract funds (owner only).

```clarity
(emergency-withdraw (amount uint))
```

Parameters:
- amount: Amount to withdraw

Returns: (ok true) on success

## Read-Only Functions

### get-stake
Retrieves stake information for an address.

```clarity
(get-stake (staker principal))
```

### get-time-lock
Retrieves time-lock information.

```clarity
(get-time-lock (owner principal) (lock-id uint))
```

### get-bonding-position
Retrieves bonding curve position.

```clarity
(get-bonding-position (holder principal))
```

### get-proposal
Retrieves proposal information.

```clarity
(get-proposal (proposal-id uint))
```

### get-voting-power
Retrieves voting power for a proposal.

```clarity
(get-voting-power (voter principal) (proposal-id uint))
```

### get-fee-balance
Retrieves accumulated fee balance.

```clarity
(get-fee-balance (recipient principal))
```

### get-total-staked
Returns the total amount currently staked.

```clarity
(get-total-staked)
```

### get-contract-paused
Returns the contract pause status.

```clarity
(get-contract-paused)
```

### get-current-block-height
Returns the current block height.

```clarity
(get-current-block-height)
```

### calculate-bonding-curve-price
Calculates the bonding curve price for a given supply.

```clarity
(calculate-bonding-curve-price (supply uint))
```

### calculate-staking-rewards
Calculates pending staking rewards for an address.

```clarity
(calculate-staking-rewards (staker principal))
```

### get-lock-count
Returns the number of time-locks for an address.

```clarity
(get-lock-count (owner principal))
```

### is-lock-expired
Checks if a time-lock has expired.

```clarity
(is-lock-expired (owner principal) (lock-id uint))
```

### check-cooldown
Checks if a cooldown period has expired.

```clarity
(check-cooldown (user principal) (action (string-ascii 64)))
```