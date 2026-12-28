# ShosGram badge manifest

This repository is the signed badge source for the ShosGram iOS client. `badges.json` is verified with Ed25519 before it is applied. The private signing seed never belongs in the repository or the app; rotate it by shipping a new client public key.

## Publish a member badge

1. Edit `badges.json` with the member Telegram numeric id as a key in `payload.badges`.
2. Re-serialize `payload` using sorted JSON keys and compact separators.
3. Sign those exact bytes with the offline Ed25519 key.
4. Replace `signature` with standard Base64 and commit the manifest.

The iOS client accepts only schema `1`, owner id `8729626438`, valid numeric peer ids, enabled badges, and a valid signature. Badge ownership and styling are not tied to crypto payment providers.

## Key rotation

The checked-in manifest is signed by the public key pinned in `AyuGramClientBadges.swift`. Keep the signing seed offline, never place it in GitHub Actions, and rotate by changing the pinned public key in a client release before publishing a new manifest.
