# Codebase for https://joshpigford.com

## Art gallery

Hatchbox runs `bin/rails nft:sync_all` daily at 09:17 UTC. After migrations,
the first run imports the configured wallets and caches previews before videos
and full images. Later runs retry missing media. Run `bin/rails nft:media` to
retry just the downloads.

Set `ALCHEMY_API_KEY`, `NFT_CONTRACT_ADDRESS` (Ethereum address or ENS) and
`TEZOS_CONTRACT_ADDRESS` (Tezos wallet). Production defaults to Hatchbox’s shared
storage directory. To use R2 for new NFT uploads, set all four variables in
`config/storage.yml`’s `cloudflare` service, including `CLOUDFLARE_ACCOUNT_ID`,
`CLOUDFLARE_ACCESS_KEY_ID`, `CLOUDFLARE_SECRET_ACCESS_KEY` and `CLOUDFLARE_BUCKET`.
Existing files stay on their original storage service. Development and tests use disk storage.

Hide imported art to keep it off the site. Deleting an entry still in the wallet
allows the next sync to import it again. Sales and spam flags are tracked
separately from visibility. Manually entered pieces stay under manual control.
