# 🔐 MultiSig Wallet — Solidity

A secure and gas-optimized **Multi-Signature Wallet** built in Solidity, tested with Foundry, and deployed on **Arbitrum Sepolia**. This wallet requires **N out of M owners** to approve a transaction before it can be executed.

## 🚀 Features

- **Custom Transaction Logic**
  - Submit, confirm, and execute ETH transfers with data payloads.
- **Owner Management**
  - `address[] owners` with `onlyOwner` protection and unique enforcement.
- **Execution Safety**
  - Prevents replay, double execution, and insufficient balance calls.
- **Security-Oriented Design**
  - Strict `require` chains.
  - `fallback()` and `receive()` tested and supported.
- **Foundry Testing**
  - 90%+ coverage with deep unit tests.
  - Tests for reverts, events, access control, and edge cases.
- **Gas Optimized**
  - Minimal storage writes, optimized constructor.
- **Deployed On**
  - [Arbitrum Sepolia](https://sepolia.arbiscan.io)

## 🧱 Tech Stack

- **Solidity** `^0.8.24`
- **Foundry** for testing and scripting
- **forge-std** and `vm` cheatcodes
- **Hardcoded Owners** (in deployment script)
- **No OpenZeppelin dependencies** — fully custom logic

## 🧪 Tests

Key test coverage includes:

- ✅ Submitting transactions
- ✅ Confirming and executing only after quorum
- ✅ Revert on insufficient confirmations or replays
- ✅ Event emission via `vm.expectEmit`
- ✅ ETH reception via `receive()` and `fallback()`

## 📜 Key Contracts

### `MultiSigWallet.sol`

Main wallet logic, including:

- `submitTransaction(address to, uint value, bytes data)`
- `confirmTransaction(uint txId)`
- `executeTransaction(uint txId)`
- `getTransaction(uint txId)`
- `getOwners()`, `getBalance()`
- `receive()` and `fallback()`

### `DeployMultiSigWallet.s.sol`

Automates deployment using `forge script`, with predefined owners.

```solidity
owners.push(OWNER1);
owners.push(OWNER2);
owners.push(OWNER3);
```

## 🛠️ Setup

### Install Foundry

```bash
curl -L https://foundry.paradigm.xyz | bash
foundryup
```

## 🧪 Run Tests

```bash
forge test -vv
```

## 🚀 Run Script

```bash
forge script script/DeployMultiSigWallet.s.sol --rpc-url <your-rpc> --private-key <your-key> --broadcast
```

## 📄 License

MIT — feel free to use, fork, and build on top of this project!

## 👨‍💻 Author

Built with ❤️ by Vinay Vig
