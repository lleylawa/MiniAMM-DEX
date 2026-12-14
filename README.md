# MiniAMM — Decentralized Token Exchange

## Overview

MiniAMM is an educational automated market maker (AMM) inspired by Uniswap V2. It supports one pair of ERC20 tokens and allows users to exchange tokens without an order book. Liquidity providers receive ERC20 liquidity provider (LP) tokens called MiniAMM LP (MLP).

## Features

- Add and remove liquidity.
- Swap token A for token B and vice versa.
- Charge a 0.3% swap fee that remains in the pool.
- Calculate proportional deposits and expected swap amounts.
- Protect users with minimum output and minimum share parameters.
- Handle direct token donations through `sync` and `skim`.

## Architecture

```mermaid
flowchart TD
    U[User] -->|Approve tokens| T[ERC20 Token A and Token B]
    U -->|Add liquidity / Remove liquidity / Swap| A[MiniAMM]
    A --> R[Internal reserves A and B]
    A -->|Mint or burn| L[MLP tokens]
    A -->|Safe token transfers| T
```

MiniAMM inherits ERC20 and ReentrancyGuard from OpenZeppelin. SafeERC20 is used for token transfers. TestToken provides standard ERC20 tokens for local testing.

## AMM mathematics

Let x and y be the internal reserves of token A and token B. The constant-product model is:

$$k = xy$$

### Proportional quote

$$q = \left\lfloor\frac{aR_{out}}{R_{in}}\right\rfloor$$

This calculation preserves the reserve ratio, subject to integer rounding. It is not a swap quote.

### Swap output

With input amount a, the effective input after the 0.3% fee is 0.997a. The constant-product equation for pricing is:

$$(R_{in}+0.997a)(R_{out}-b)=R_{in}R_{out}$$

Expanding and rearranging gives:

$$b(R_{in}+0.997a)=0.997aR_{out}$$

The Solidity implementation uses integer arithmetic:

$$b=\left\lfloor\frac{997aR_{out}}{1000R_{in}+997a}\right\rfloor$$

The full input enters the reserve, so the actual product after a successful swap is greater than or equal to the previous product, assuming standard ERC20 tokens. Integer division rounds down.

### Required input

Rearranging the output equation gives the input required for a desired output b:

$$a=\left\lfloor\frac{1000R_{in}b}{997(R_{out}-b)}\right\rfloor+1$$

The extra base unit makes the calculation conservative, including when the division is exact. The desired output must be positive and smaller than the output reserve.

### Price example

Suppose the pool contains 10,000 token A and 10,000 token B. A user swaps 1,000 token A. The fee is 3 token A and the output is approximately 906.6109 token B. The new reserves are approximately 11,000 token A and 9,093.3891 token B.

The reserve-ratio spot price of A in B changes from 1 to approximately 0.8267. The average execution price is approximately 0.9066 B per A. The following diagram illustrates independent swaps starting from the same initial reserves, not consecutive trades.

```mermaid
xychart-beta
    title "Spot price of A after an A-to-B swap"
    x-axis "Input A" [0, 1000, 2000, 3000, 4000, 5000]
    y-axis "B per A" 0 --> 1
    line [1.0, 0.8267, 0.6948, 0.5921, 0.5106, 0.4449]
```

Larger trades cause greater price impact. Values are illustrative and rounded.

## Liquidity

For the first deposit, the total initial shares are floor(sqrt(amountA * amountB)). The contract locks 1,000 LP base units at the dead address and mints the remaining shares to the provider.

For later deposits, the contract selects amounts that match the current reserve ratio, subject to rounding. Only the used amounts are transferred. With current LP supply S, minted shares are:

$$L=\min\left(\left\lfloor\frac{usedA\cdot S}{x}\right\rfloor,\left\lfloor\frac{usedB\cdot S}{y}\right\rfloor\right)$$

When removing L shares, the provider receives floor(L*x/S) token A and floor(L*y/S) token B. The shares are burned and reserves are updated.

## Contract functions

| Function | Purpose |
| --- | --- |
| `quote` | Calculate proportional token amounts |
| `getAmountOut` | Calculate swap output with the fee |
| `addLiquidity` | Deposit tokens and mint LP shares |
| `removeLiquidity` | Burn LP shares and withdraw tokens |
| `swap` | Exchange an exact input amount |
| `getAmountIn` | Calculate conservative required input |
| `sync` | Update reserves to actual balances |
| `skim` | Transfer excess balances without updating reserves |

Users must approve the AMM to spend their input tokens before adding liquidity or swapping. Amounts are expressed in token base units. TestToken uses 18 decimals.

## Security and limitations

- ReentrancyGuard protects state-changing pool functions.
- SafeERC20 handles standard token transfers.
- Reserves are updated before outgoing transfers.
- Zero amounts, invalid swap tokens, invalid recipients and insufficient outputs are rejected where applicable.
- Minimum share and output parameters provide slippage protection when set appropriately.
- Internal reserves are tracked separately from actual token balances. Direct donations do not automatically update reserves. Anyone may call sync or skim; donated tokens are not guaranteed to remain recoverable by their sender.
- The pool is designed for standard ERC20 tokens, not fee-on-transfer, rebasing or malicious tokens.
- The reserve ratio is not a manipulation-resistant price oracle. There is no deadline parameter or multi-hop routing.
- This is an educational project, not an audited production exchange. Liquidity provision involves price exposure and impermanent loss.

## Installation and testing

Install Git and Foundry, clone the repository, and open its root directory. If dependencies are stored as Git submodules, initialize them:

```bash
git submodule update --init --recursive
```

If dependencies are missing, install them:

```bash
forge install OpenZeppelin/openzeppelin-contracts
forge install foundry-rs/forge-std
```

Compile and run tests:

```bash
forge build
forge test -vv
```

Run individual suites:

```bash
forge test --match-contract MiniAMMFuzzTest -vv
forge test --match-contract MiniAMMInvariantTest -vv
```

## Testing results

The Foundry suites were reported as passing locally after NatSpec documentation was added:

| Suite | Tests passed |
| --- | ---: |
| Fuzz testing | 7 |
| Invariant testing | 6 |
| Total | 13 |

Fuzz tests use 256 runs per test. Invariant tests use 128 runs with a depth of 50 calls. They check reserve consistency, locked minimum liquidity, positive reserves and non-decreasing constant product during swaps. These are bounded tests, not a formal proof of security.

A separate Remix unit test suite was prepared with 19 test functions; its final execution results are not yet confirmed here.

## Project structure

```text
MiniAMM-DEX/
├── src/
│   ├── MiniAMM.sol
│   └── TestToken.sol
├── test/
│   ├── MiniAMMFuzz.t.sol
│   └── MiniAMMInvariant.t.sol
├── lib/
├── foundry.toml
└── README.md
```

## License

The Solidity contract uses the MIT SPDX license identifier.
