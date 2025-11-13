# Stacks Randomness Generator Contract

A secure, verifiable on-chain randomness generator smart contract built for the Stacks blockchain using Clarity.

## Overview

This smart contract provides a two-step randomness generation mechanism that leverages future block hashes to create unpredictable, verifiable random numbers. The contract prevents manipulation by requiring a minimum block delay between request and fulfillment.

## Features

- **Verifiable Randomness**: Uses block hashes combined with user-provided seeds
- **Two-Step Process**: Request randomness in one transaction, fulfill in another after block delay
- **Range Support**: Generate random numbers within specified ranges
- **Request Tracking**: Maintains history of all randomness requests per user
- **Owner Controls**: Configurable minimum block delay for security
- **No External Dependencies**: Pure on-chain solution with no oracle requirements

## How It Works

1. **Request Phase**: User calls `request-random` with a seed value
   - Contract stores request with current block height
   - Returns a unique request ID

2. **Wait Period**: Minimum block delay must pass (default: 1 block)
   - Prevents miners from manipulating outcomes
   - Ensures unpredictable future block hash

3. **Fulfill Phase**: User calls `fulfill-random` with request ID
   - Contract retrieves block hash from delayed block
   - Combines block hash with request ID to generate random number
   - Marks request as fulfilled and stores result

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts

### Setup

```bash
# Clone the repository
git clone <your-repo-url>
cd stacks-randomness-generator

# Initialize Clarinet project (if not already)
clarinet integrate

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

## Usage

### Requesting Random Numbers

```clarity
;; Request a random number with seed value
(contract-call? .randomness-generator request-random u12345)
;; Returns: (ok u0) - Request ID is 0
```

### Fulfilling Requests

```clarity
;; After minimum block delay, fulfill the request
(contract-call? .randomness-generator fulfill-random u0)
;; Returns: (ok u987654321) - The random number
```

### Getting Random in Range

```clarity
;; Get random number between 1 and 100 from fulfilled request
(contract-call? .randomness-generator get-random-in-range u0 u1 u100)
;; Returns: (ok u42) - Random number in range [1, 100]
```

### Read-Only Functions

```clarity
;; Check if request is ready to fulfill
(contract-call? .randomness-generator is-request-ready u0)

;; Get request details
(contract-call? .randomness-generator get-request u0)

;; Get user's request history
(contract-call? .randomness-generator get-user-requests tx-sender)

;; Get current minimum block delay
(contract-call? .randomness-generator get-min-block-delay)
```

## API Reference

### Public Functions

#### `request-random`
```clarity
(define-public (request-random (seed uint)) (response uint uint))
```
Creates a new randomness request.
- **Parameters**: `seed` - User-provided seed value (must be > 0)
- **Returns**: Request ID or error code
- **Errors**: `err-invalid-seed` (u101)

#### `fulfill-random`
```clarity
(define-public (fulfill-random (request-id uint)) (response uint uint))
```
Fulfills a randomness request after minimum block delay.
- **Parameters**: `request-id` - ID from request-random call
- **Returns**: Random number or error code
- **Errors**: 
  - `err-request-not-found` (u102)
  - `err-request-already-fulfilled` (u103)
  - `err-unauthorized` (u104)

#### `get-random-in-range`
```clarity
(define-public (get-random-in-range (request-id uint) (min-val uint) (max-val uint)) (response uint uint))
```
Returns random number scaled to specific range.
- **Parameters**: 
  - `request-id` - Fulfilled request ID
  - `min-val` - Minimum value (inclusive)
  - `max-val` - Maximum value (inclusive)
- **Returns**: Random number in range [min-val, max-val]
- **Errors**: `err-request-not-found` (u102), `err-invalid-seed` (u101)

#### `set-min-block-delay`
```clarity
(define-public (set-min-block-delay (new-delay uint)) (response bool uint))
```
Sets minimum block delay (owner only).
- **Parameters**: `new-delay` - New minimum delay in blocks
- **Returns**: Success boolean or error code
- **Errors**: `err-owner-only` (u100), `err-invalid-seed` (u101)

### Read-Only Functions

#### `get-request`
Returns request details for given ID.

#### `get-user-requests`
Returns list of request IDs for given principal.

#### `is-request-ready`
Checks if request can be fulfilled (enough blocks have passed).

#### `get-request-nonce`
Returns current request counter.

#### `get-min-block-delay`
Returns minimum block delay setting.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Only contract owner can perform this action |
| u101 | `err-invalid-seed` | Invalid seed value or parameter |
| u102 | `err-request-not-found` | Request ID doesn't exist or not fulfilled |
| u103 | `err-request-already-fulfilled` | Request has already been fulfilled |
| u104 | `err-unauthorized` | Caller is not the original requester |

## Security Considerations

### Block Delay Protection
The minimum block delay prevents miners from manipulating randomness by choosing whether to include transactions. A delay of 1-2 blocks is typically sufficient.

### Seed Selection
Users should provide unpredictable seeds. Consider using:
- Current timestamp
- User-specific data
- Transaction hash
- Combination of multiple sources

### Request Fulfillment
Only the original requester can fulfill their request, preventing front-running attacks.

### Limitations
- Randomness depends on block hash unpredictability
- Not suitable for extremely high-value applications without additional security layers
- Miners have marginal influence on single block hashes (though this is economically impractical for most use cases)

## Use Cases

- **Gaming**: Dice rolls, loot drops, card shuffling
- **NFTs**: Random trait generation, reveal mechanisms
- **DAOs**: Random selection of committee members
- **Lotteries**: Fair winner selection
- **Airdrops**: Random recipient selection

## Testing

Create a test file `tests/randomness-generator_test.ts`:

```typescript
import { Clarinet, Tx, Chain, Account, types } from 'https://deno.land/x/clarinet@v1.0.0/index.ts';
import { assertEquals } from 'https://deno.land/std@0.90.0/testing/asserts.ts';

Clarinet.test({
    name: "Can request random number",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get('deployer')!;
        
        let block = chain.mineBlock([
            Tx.contractCall('randomness-generator', 'request-random', 
                [types.uint(12345)], deployer.address)
        ]);
        
        block.receipts[0].result.expectOk().expectUint(0);
    },
});
```

## Contributing

Contributions are welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Submit a pull request