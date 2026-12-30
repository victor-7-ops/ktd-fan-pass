# KTD Fan Pass

ERC-721 membership pass for [KIDZ THESE DAYS](https://www.instagram.com/kidzthesedaysofficial), a Cebu City indie pop-rock band. Fans mint a limited pass; holding it gates access to members-only content. Built as a smart-contract portfolio piece — Solidity + Foundry on the backend, wagmi/viem + RainbowKit on the frontend.

> **Testnet only.** Deployed to Base Sepolia. No real funds are used anywhere in this project — do not send mainnet ETH to any address here.

## Goals

- Ship a complete, real-world ERC-721 flow end to end: contract → tests → deployed + verified on a block explorer → live minting UI → token-gated page.
- Demonstrate secure contract patterns an interviewer would probe: checks-effects-interactions, custom errors over require strings, safe ETH withdrawal, supply-cap enforcement.
- Reach 100% test coverage (lines/statements/branches/functions) on the core contract, including failure paths that are easy to skip (owner rejecting ETH, non-existent token queries).
- Keep the whole thing self-contained and reproducible from a fresh clone — no hidden manual setup steps.

## Stack

| Layer | Tech |
|---|---|
| Contract | Solidity ^0.8.20, OpenZeppelin v5 (`ERC721`, `Ownable`) |
| Testing | Foundry (`forge test`, `forge coverage`) |
| Network | Base Sepolia (testnet) |
| Frontend | Next.js 14, wagmi/viem, RainbowKit |
| Deploy | Vercel |

## Contract — `src/KtdFanPass.sol`

- `mint()` — payable, `msg.value >= price`, hard-capped at `MAX_SUPPLY` (100).
- `tokenURI(uint256)` — static metadata JSON.
- `hasPass(address)` — read-only helper for frontend gating logic.
- `withdraw()` — owner-only, pulls full contract balance via `.call{value:}`, reverts cleanly (`WithdrawFailed`) if the receiver can't accept ETH.
- Custom errors throughout (`InsufficientPayment`, `SupplyCapReached`, `WithdrawFailed`) instead of `require` strings — cheaper deploy and revert gas.

## Test coverage

11 tests, 100% lines/statements/branches/functions on the contract:

```
forge coverage --report summary
```

| File | Lines | Statements | Branches | Functions |
|---|---|---|---|---|
| `src/KtdFanPass.sol` | 100% | 100% | 100% | 100% |

Covers the obvious paths (mint success, underpayment, supply cap, non-owner withdraw) plus two easy-to-miss edge cases:
- `withdraw()` reverting when the owner is a contract with no `receive()`/`fallback()`.
- `tokenURI()` reverting for a token that was never minted.

## Local development

```shell
git clone <this-repo>
cd ktd-fan-pass
forge install          # pulls forge-std + OpenZeppelin
forge build
forge test
forge coverage --report summary
```

## Deployment

```shell
cp .env.example .env   # fill in RPC URL, throwaway deployer key, Basescan API key
forge create src/KtdFanPass.sol:KtdFanPass --rpc-url $BASE_SEPOLIA_RPC_URL --broadcast --verify
```

**TODO:** a dedicated `script/Deploy.s.sol` Foundry deploy script is not written yet — the
command above uses `forge create` directly against the contract as a stand-in until that script
exists.

## Security notes

- Supply is hard-capped in the contract, not just the UI.
- `withdraw()` is `onlyOwner` and reads the balance once before sending (checks-effects-interactions) — no reentrancy surface even though it uses `.call` instead of `.transfer`.
- Deployer key in `.env` is a throwaway testnet-only key. `.env` is gitignored; `.env.example` documents the shape without secrets.
- OpenZeppelin v5 contracts used as-is for `ERC721`/`Ownable` rather than reimplementing token/access-control primitives.

## Status

- [x] Contract written, 11/11 tests passing, 100% coverage
- [ ] Deployed + verified on Base Sepolia
- [ ] Frontend mint UI
- [ ] Token-gated content page
- [ ] Deployed to Vercel
