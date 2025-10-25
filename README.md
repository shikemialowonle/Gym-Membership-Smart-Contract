# Gym Membership Smart Contract

A comprehensive Clarity smart contract for managing gym memberships, payments, check-ins, and trainer assignments on the Stacks blockchain.

## Overview

This smart contract provides a complete solution for gym operations including membership registration, renewals, daily check-ins, trainer management, and financial tracking. All payments are processed in STX tokens with automatic revenue tracking.

## Features

### 🎫 Membership Management
- **Register Membership**: Sign up with three tier options (Basic, Premium, VIP)
- **Renew Membership**: Extend existing memberships seamlessly
- **Cancel Membership**: Deactivate membership at any time
- **Expiry Tracking**: Automatic expiration based on block height

### 📊 Membership Tiers

| Tier | Price | Duration | Benefits |
|------|-------|----------|----------|
| Basic | 1 STX | 30 days | Gym access |
| Premium | 2.5 STX | 30 days | Gym + Classes |
| VIP | 5 STX | 30 days | All + Personal Trainer |

### ✅ Check-in System
- Daily check-in validation
- Prevents duplicate check-ins per day
- Tracks total check-ins per member
- Validates membership status and expiry

### 👨‍🏫 Trainer Management
- Register trainers (admin only)
- Assign trainers to members with session limits
- Track completed training sessions
- Deactivate trainers when needed

### 💰 Financial Tracking
- Automatic STX payment processing
- Total revenue tracking
- Individual payment history
- Secure fund withdrawal for contract owner

## Contract Functions

### Public Functions (Members)

#### `register-membership`
```clarity
(register-membership (tier-id uint))
```
Register a new gym membership with the specified tier. Requires payment in STX.

**Parameters:**
- `tier-id`: Membership tier (1=Basic, 2=Premium, 3=VIP)

**Returns:** `(ok true)` on success

---

#### `renew-membership`
```clarity
(renew-membership (tier-id uint))
```
Renew existing membership. Extends expiry date from current expiry or current block height.

**Parameters:**
- `tier-id`: Membership tier to renew

**Returns:** `(ok true)` on success

---

#### `check-in`
```clarity
(check-in)
```
Record daily gym check-in. Validates membership status and prevents duplicate check-ins.

**Returns:** `(ok true)` on success

---

#### `cancel-membership`
```clarity
(cancel-membership)
```
Cancel your active membership.

**Returns:** `(ok true)` on success

---

#### `complete-training-session`
```clarity
(complete-training-session)
```
Mark a training session as complete. Decrements remaining sessions.

**Returns:** `(ok true)` on success

---

### Read-Only Functions

#### `get-member-info`
```clarity
(get-member-info (member principal))
```
Retrieve complete member information including tier, dates, payments, and check-ins.

---

#### `is-membership-active`
```clarity
(is-membership-active (member principal))
```
Check if a member's membership is currently active and not expired.

**Returns:** `(ok bool)` - true if active and not expired

---

#### `has-checked-in-today`
```clarity
(has-checked-in-today (member principal))
```
Check if member has already checked in today.

**Returns:** `(ok bool)` - true if checked in today

---

#### `get-membership-tier`
```clarity
(get-membership-tier (tier-id uint))
```
Get details of a specific membership tier.

---

#### `get-total-members`
```clarity
(get-total-members)
```
Get total number of registered members.

---

#### `get-total-revenue`
```clarity
(get-total-revenue)
```
Get total revenue collected by the gym.

---

### Admin Functions (Owner Only)

#### `register-trainer`
```clarity
(register-trainer (name (string-ascii 50)))
```
Register a new trainer in the system.

---

#### `assign-trainer`
```clarity
(assign-trainer (member principal) (trainer principal) (sessions uint))
```
Assign a trainer to a member with specified number of sessions.

---

#### `add-membership-tier`
```clarity
(add-membership-tier (tier-id uint) (name (string-ascii 30)) 
                     (price uint) (duration uint) (benefits (string-ascii 100)))
```
Create or update a membership tier.

---

#### `deactivate-trainer`
```clarity
(deactivate-trainer (trainer principal))
```
Deactivate a trainer's account.

---

#### `update-gym-name`
```clarity
(update-gym-name (new-name (string-ascii 50)))
```
Update the gym's name.

---

#### `withdraw-funds`
```clarity
(withdraw-funds (amount uint) (recipient principal))
```
Withdraw STX from the contract (owner only).

---

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | `err-owner-only` | Function restricted to contract owner |
| u101 | `err-not-found` | Record not found |
| u102 | `err-already-exists` | Record already exists |
| u103 | `err-expired` | Membership has expired |
| u104 | `err-insufficient-payment` | Payment amount too low |
| u105 | `err-invalid-duration` | Invalid duration specified |
| u106 | `err-not-active` | Membership not active |
| u107 | `err-already-checked-in` | Already checked in today |

## Usage Example

### Registering a Membership
```clarity
;; Register for Premium tier (tier-id: 2)
(contract-call? .gym-membership register-membership u2)
```

### Daily Check-in
```clarity
;; Check in to the gym
(contract-call? .gym-membership check-in)
```

### Renewing Membership
```clarity
;; Renew with VIP tier (tier-id: 3)
(contract-call? .gym-membership renew-membership u3)
```

### Checking Membership Status
```clarity
;; Check if membership is active
(contract-call? .gym-membership is-membership-active 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Technical Details

- **Blockchain**: Stacks
- **Language**: Clarity
- **Time Unit**: Block height (1 day ≈ 144 blocks)
- **Payment Token**: STX
- **Contract Size**: 299 lines

## Security Features

✅ Owner-only admin functions  
✅ Membership validation on all operations  
✅ Expiry date verification  
✅ Duplicate check-in prevention  
✅ Payment verification before service  
✅ Comprehensive error handling  
✅ Safe STX transfer using built-in functions  

## Deployment

1. Deploy the contract to Stacks blockchain
2. Contract owner is set to the deployer's address
3. Three default membership tiers are pre-configured
4. Gym name defaults to "FitChain Gym"

## Future Enhancements

- Multi-gym support with location tracking
- Referral rewards system
- Class booking functionality
- Equipment usage tracking
- Membership freezing capability
- NFT-based membership badges

