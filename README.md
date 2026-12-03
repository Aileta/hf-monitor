# Health factor monitor

Страница для телефона: показывает health factor и цену ликвидации займов
в Fluid (Ethereum) и Jupiter Lend (Solana). Данные берутся в браузере
напрямую из открытых источников, без своего сервера.

## Что показывает

- Health factor = залог × цена оракула × порог ликвидации / долг.
- Цену SOL / ETH, при которой health factor = 1: цена ликвидации LST-токена
  (JupSOL, wstETH), пересчитанная через текущий курс LST к SOL / ETH.
- Полоску «нагрузки» (1 / HF): справа — ликвидация. Цвет: зелёный — HF ≥ 1,40,
  жёлтый — 1,15–1,40, красный — ниже 1,15.

## Источники данных

| Что | Откуда |
|---|---|
| Позиция Fluid (залог, долг, порог, оракул) | `api.fluid.instadapp.io/v2/1/nfts/<номер>` |
| Хранилище Jupiter Lend (порог, оракул) | `lite-api.jup.ag/lend/v1/borrow/vaults` |
| Позиция Jupiter Lend (залог, долг) | узел Solana `solana-rpc.publicnode.com` через SDK `@jup-ag/lend` (`jupread.js`) |
| Цены SOL, ETH | `api.coinbase.com/v2/prices/<SYM>-USD/spot` |

Официальный узел `api.mainnet-beta.solana.com` отклоняет запросы из браузера,
поэтому используется publicnode.

## Настройка

Номера позиций задаются только в адресе страницы после `#` (настроек на странице нет):
`#f=<NFT Fluid>&v=<vault Jupiter>&p=<позиция Jupiter>`. Они хранятся только
в браузере. Адреса кошельков и номера позиций в репозиторий не кладутся.

## Сборка `jupread.js`

```bash
cd src && npm install && npm run build
```

`jupread.js` — сборка SDK `@jup-ag/lend` (MIT) и его зависимостей для браузера.
