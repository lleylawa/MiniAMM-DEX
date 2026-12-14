
# MiniAMM — Decentralized Exchange

MiniAMM is a simplified decentralized exchange inspired by
Uniswap V2. It uses the constant product market maker model
to exchange two ERC-20 tokens without a centralized intermediary.

The project includes Solidity smart contracts, automated tests,
a web interface, MetaMask integration, and local blockchain
deployment using Foundry and Anvil.

## Features

- Exchange Token A for Token B and vice versa.
- Add and remove liquidity.
- Receive ERC-20 LP tokens.
- Automatic price calculation.
- 0.3% swap fee.
- Slippage protection.
- Reentrancy protection.
- Minimum liquidity locking.
- Reverse swap calculation using getAmountIn.
- Reserve synchronization using sync.
- Excess token recovery using skim.
- Web interface with MetaMask integration.
- Local blockchain backup and recovery.

## Technologies

| Technology | Purpose |
|---|---|
| Solidity | Smart contract development |
| OpenZeppelin | ERC-20 and security components |
| Foundry | Compilation and automated testing |
| Anvil | Local Ethereum blockchain |
| HTML | Frontend structure |
| CSS | Frontend styling |
| JavaScript | Frontend functionality |
| ethers.js | Blockchain interaction |
| MetaMask | Wallet and transaction signing |
| Python | Local web server and state recovery |

## Project Structure

    MiniAMM-DEX/
    ├── src/
    │   ├── MiniAMM.sol
    │   └── TestToken.sol
    ├── test/
    │   ├── MiniAMMUnit.t.sol
    │   ├── MiniAMMFuzz.t.sol
    │   └── MiniAMMInvariant.t.sol
    ├── frontend/
    │   ├── index.html
    │   ├── style.css
    │   └── app.js
    ├── scripts/
    │   ├── start_anvil.sh
    │   ├── start_frontend.sh
    │   └── restore_state.py
    ├── lib/
    ├── foundry.toml
    ├── .gitignore
    └── README.md

## System Architecture

```mermaid
flowchart TD
    U[User] --> F[Web Frontend]
    F --> E[ethers.js]
    E --> M[MetaMask]
    M --> B[Anvil Blockchain]
    B --> C[MiniAMM Smart Contract]
    C --> A[Token A]
    C --> T[Token B]
    C --> L[LP Tokens]
```

## How the AMM Works

MiniAMM uses the constant product formula:

    x * y = k

Where:

- x is the reserve of Token A.
- y is the reserve of Token B.
- k is the product of both reserves.

During swaps, the product of the reserves must not decrease.

### Swap Formula Derivation

Let dx be the input amount and dy be the output amount.

    x * y = k

    effectiveInput = dx * 997 / 1000

    (x + effectiveInput) * (y - dy) = x * y

    y - dy = x * y / (x + effectiveInput)

    dy = y * effectiveInput / (x + effectiveInput)

Therefore:

    amountOut = (amountIn * 997 * reserveOut)
              / (reserveIn * 1000 + amountIn * 997)

Solidity integer division rounds the result down.

The 0.3% fee remains inside the liquidity pool.

### Price Impact

Larger trades change the reserve ratio more significantly.

For an initial pool containing 10,000 units of each token:

| Input Token A | Output Token B (approx.) |
|---:|---:|
| 100 | 98.72 |
| 500 | 474.83 |
| 1000 | 906.61 |
| 2000 | 1662.50 |
| 5000 | 3326.66 |

```mermaid
xychart-beta
    title "Swap Size and Post-Swap Pool Price"
    x-axis ["0", "100", "500", "1000", "2000", "5000"]
    y-axis "Token B per Token A" 0 --> 1
    line [1, 0.9803, 0.9072, 0.8267, 0.6948, 0.4449]
```

As the trade size increases, the price of Token A in
terms of Token B decreases.

## Liquidity Management

### Adding Liquidity

The first liquidity provider determines the initial
ratio of the two tokens.

    totalShares = sqrt(amountA * amountB)

The first 1000 smallest units of LP tokens are permanently
locked at the DEAD address.

    providerShares = totalShares - MINIMUM_LIQUIDITY

For later deposits, the contract calculates proportional
amounts according to the existing reserve ratio.

Excess tokens are not transferred to the pool.

### Removing Liquidity

Liquidity providers can burn LP tokens to receive their
proportional share of both reserves.

    amountA = shares * reserveA / totalSupply

    amountB = shares * reserveB / totalSupply

The permanently locked minimum liquidity prevents the
last provider from completely emptying the pool.

## Smart Contract Functions

| Function | Description |
|---|---|
| quote | Calculates proportional token amounts |
| getAmountOut | Calculates swap output |
| addLiquidity | Deposits tokens and mints LP shares |
| removeLiquidity | Burns LP shares and returns tokens |
| swap | Exchanges one token for another |
| getAmountIn | Calculates the required swap input |
| sync | Updates reserves using actual balances |
| skim | Transfers excess tokens without changing reserves |

## Security Model

### Slippage Protection

Users can specify minimum acceptable output amounts.

If the calculated result is below the minimum value,
the transaction reverts.

The contract supports:

- minShares
- minAmountOut
- minAmountA
- minAmountB

### Reentrancy Protection

State-changing AMM functions use OpenZeppelin's
ReentrancyGuard and the nonReentrant modifier.

The contract updates reserves before outgoing token
transfers to reduce reentrancy risks.

### LP Inflation Protection

The contract permanently locks the first 1000 smallest
LP units at the DEAD address.

This makes first-depositor share inflation attacks
more expensive.

### Internal Reserve Accounting

The contract maintains reserveA and reserveB separately
from actual ERC-20 balances.

Direct token transfers do not automatically change
the recorded reserves or the calculated pool price.

### Input Validation

The contract rejects invalid operations, including:

- Zero input amounts.
- Unsupported swap tokens.
- Zero recipient addresses.
- Insufficient output amounts.
- Invalid liquidity withdrawals.

## Automated Testing

The project contains 28 automated Foundry tests.

| Test Category | Tests | Result |
|---|---:|---|
| Unit Tests | 15 | Passed |
| Fuzz Tests | 7 | Passed |
| Invariant Tests | 6 | Passed |
| Total | 28 | Passed |

Unit tests verify specific expected results and edge cases.

Fuzz tests verify contract behavior with randomized inputs.

Invariant tests verify important properties during
sequences of liquidity operations and swaps.

The main swap invariant is:

    reserveA_after * reserveB_after
    >= reserveA_before * reserveB_before

This property applies to swaps, not liquidity withdrawals.

### Run Tests

```bash
forge test -vv
```

Run individual test categories:

```bash
forge test --match-contract MiniAMMUnitTest -vv
forge test --match-contract MiniAMMFuzzTest -vv
forge test --match-contract MiniAMMInvariantTest -vv
```

## Installation

Requirements:

- Git
- Foundry
- Python 3
- MetaMask browser extension

Clone the repository:

```bash
git clone --recurse-submodules https://github.com/lleylawa/MiniAMM-DEX.git
cd MiniAMM-DEX
```

Install or initialize dependencies if necessary:

```bash
git submodule update --init --recursive
```

Compile the contracts:

```bash
forge build
```

Run the automated tests:

```bash
forge test -vv
```

## Local Deployment

### Step 1: Start Anvil

```bash
bash scripts/start_anvil.sh
```

Network configuration:

| Parameter | Value |
|---|---|
| Network Name | Anvil Local |
| RPC URL | http://127.0.0.1:8545 |
| Chain ID | 31337 |
| Currency Symbol | ETH |

### Step 2: Deploy Token A

In a separate terminal:

```bash
forge create src/TestToken.sol:TestToken \
  --rpc-url http://127.0.0.1:8545 \
  --from 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266 \
  --unlocked --broadcast \
  --constructor-args "Token A" "TKA"
```

Save the deployed Token A address.

### Step 3: Deploy Token B

```bash
forge create src/TestToken.sol:TestToken \
  --rpc-url http://127.0.0.1:8545 \
  --from 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266 \
  --unlocked --broadcast \
  --constructor-args "Token B" "TKB"
```

Save the deployed Token B address.

### Step 4: Deploy MiniAMM

Replace TOKEN_A_ADDRESS and TOKEN_B_ADDRESS
with the actual deployed token addresses.

```bash
forge create src/MiniAMM.sol:MiniAMM \
  --rpc-url http://127.0.0.1:8545 \
  --from 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266 \
  --unlocked --broadcast \
  --constructor-args TOKEN_A_ADDRESS TOKEN_B_ADDRESS
```

Save the deployed MiniAMM address.

### Step 5: Start Frontend

On Windows using Git Bash:

```bash
bash scripts/start_frontend.sh
```

Alternatively:

```bash
cd frontend
python3 -m http.server 8000
```

Open:

http://localhost:8000

### Step 6: Connect MetaMask

1. Add the Anvil Local network.
2. Import a development account from the Anvil terminal.
3. Connect the wallet to the frontend.
4. Enter the deployed MiniAMM contract address.
5. Click Load pool.
6. Add initial liquidity using both tokens.
7. Start exchanging tokens.

Anvil accounts are for local development only.
Never use their private keys for real cryptocurrency.

## Frontend Features

The web interface supports:

- Wallet connection.
- Contract loading.
- Reserve information.
- Token balances.
- LP token balances.
- Current pool price.
- Swap in both directions.
- Add liquidity.
- Remove liquidity.
- Transaction error handling.

## Local Blockchain Recovery

The project supports local blockchain state backup
and recovery.

Save the current state:

```bash
cast rpc anvil_dumpState \
  --rpc-url http://127.0.0.1:8545 > anvil-state.json
```

Convert the saved JSON string into a hex file:

```bash
py -c "import json; from pathlib import Path; Path('anvil-state.hex').write_text(json.loads(Path('anvil-state.json').read_text()))"
```

After restarting Anvil, restore the saved state:

```bash
py scripts/restore_state.py
```

The backup files are excluded from Git because they
contain local development state.

A new user should deploy the contracts from scratch.

## Comparison with Uniswap V2

| Feature | MiniAMM | Uniswap V2 |
|---|---|---|
| Constant product model | Yes | Yes |
| Swap fee | 0.3% | 0.3% |
| LP tokens | Yes | Yes |
| Multiple trading pairs | No | Yes |
| Factory contract | No | Yes |
| Router contract | No | Yes |
| Flash swaps | No | Yes |
| Price oracle | No | Yes |

## Known Limitations

- Supports only one token pair.
- Does not support fee-on-transfer tokens.
- Does not support rebasing tokens.
- Does not include a price oracle.
- Does not support flash swaps.
- Does not support multi-hop swaps.
- No dedicated sandwich attack protection beyond
  minimum output constraints.
- The frontend is intended for local development.
- The smart contract has not received an independent
  professional security audit.

## Conclusion

MiniAMM demonstrates the main principles of decentralized
exchanges, including automated pricing, liquidity management,
ERC-20 tokens, blockchain transactions, and smart contract
security.

The project combines smart contract development,
automated testing, and a functional web interface.
