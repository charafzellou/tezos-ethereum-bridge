# Tezos-Ethereum bridge

An unfinished, unaudited prototype of a liquidity pool based token bridge between Tezos and Ethereum, with a Solidity vault, LIGO (CameLIGO) contracts and a TypeScript Express API.

## Status

This is an unaudited prototype with no relayer, so it is not a working bridge: nothing moves anything between the two chains. Do not deploy it with real funds.

## What is implemented

| Part | File | State |
|---|---|---|
| Ethereum vault | `contracts/ethereum/contracts/LPVault.sol` | Provide and remove liquidity, admin-only `bridgeTransfer`, stake and unstake |
| Test token | `contracts/ethereum/contracts/ERC20.sol` | `GLDToken` ("Gold", "GLD"); only the deployer can mint |
| FA2 token | `contracts/tezos/src/FA2.mligo` | Single asset: `transfer`, `balance_of`, `update_operators`; no mint. Transfers carry no `token_id`, so it does not match TZIP-12 exactly |
| Tezos vault | `contracts/tezos/src/LPVault.mligo` | `provide_liquidity`, `remove_liquidity`, `bridge_transfer` (admin only), `stake`, `unstake` |
| API | `api/src/server.ts` | Route names only; every route returns HTTP 501 |
| Relayer | none | Not written |

### How the vaults behave

- One share is one token.
- Staking moves shares out of the pool for the chosen duration. `unstake` pays the tokens back once the duration has passed. The caller chooses the duration, which can be zero, and one stake per address can be active.
- No rewards are calculated or paid.
- `bridgeTransfer` pulls tokens from the admin and credits pool shares to another address on the same chain. The Ethereum vault emits a `Transfer` event that nothing listens to. The Tezos vault emits no events.
- The Tezos vault calls the `%transfer` entry point of `FA2.mligo`. Providers (and the admin, for `bridge_transfer`) must first add the vault as an operator.

## API routes

All are `POST`, unauthenticated, exist under both `/eth` and `/tezos`, and return HTTP 501 `{"error": "Not implemented"}`.

- `/provideLiquidity/:address/:amount`
- `/removeLiquidity/:address/:amount`
- `/bridgeTransfer/:address/:amount`
- `/stake/:address/:amount/:duration`
- `/unstake/:address/:amount`
- `/claimRewards/:address`

## Build and test

Node.js 22.11.0 (`.nvmrc`). The Tezos targets also need [LIGO](https://ligolang.org) 1.10.0.

```bash
make install
make build        # API, Solidity contracts and the FA2 token (needs ligo)
```

Ethereum, from `contracts/ethereum`:

```bash
npm run compile
npx hardhat test          # in-memory Hardhat network
npm run deploy:token      # in-memory network unless you pass --network
```

`npm run deploy:vault` also needs `ESGI_TOKEN_ADDRESS` and `ETH_PUBLIC_KEY` (the admin address).

Tezos vault, from `contracts/tezos`:

```bash
ligo compile contract src/LPVault.mligo
ligo run test test/lp_vault.test.mligo
```

API, from `api`:

```bash
npm test
```

## Configuration

`.env.example` lists the variables. Export the `ignition` ones in your shell, and put `PORT` in `api/.env` or export it. Only these are read:

| Variable | Read by |
|---|---|
| `PORT` | API, default 3000 (`API_PORT` is still accepted) |
| `ESGI_TOKEN_ADDRESS`, `ETH_PUBLIC_KEY` | `ignition/modules/LPVault.ts` |

The example RPC URLs point to mainnet. Nothing reads them or any private key today, so there is no reason to put a private key in this file.

## Original brief

The project was planned as: a user deposits on one chain, an off-chain relayer sees the event and releases tokens on the other, and stakers earn rewards. The relayer and the rewards were not built.

## Licence

[GNU Affero General Public License v3.0](LICENSE). `FA2.mligo` carries the notice "copyright Wulfman Corporation 2021".
