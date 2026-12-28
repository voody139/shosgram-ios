# ShosGram iOS

This repository contains the custom ShosGram iOS source. The source tree is the complete working tree from the forge; the signed badge manifest is published separately at `voody139/shosgram-badges`.

## Badge trust model

- `AyuGramClientBadges.swift` pins an Ed25519 public key and accepts only a valid signed manifest.
- `payload.ownerId` is fixed to `8729626438`.
- Badge membership and styling come from `badges.json`; there are no crypto payment providers or payment webhooks in the badge path.
- The private signing seed stays offline and is not stored in GitHub or in the client.

## Build

Use the existing GitHub Actions iOS workflow on macOS/Xcode. The Android execution environment can run the relay JavaScript and Python static checks, but it cannot compile the iOS target.
