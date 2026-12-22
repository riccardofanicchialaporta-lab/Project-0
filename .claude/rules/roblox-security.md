---
paths:
  - "src/**"
---

# Roblox security requirements

All valuable state changes must be server-authoritative. The client may request an action; the server decides whether it is valid and applies the result.

Protect at minimum: Coins/currency, inventory, crop/animal ownership, harvest/sell, stealing/transfers, merging, purchases, XP/levels, trait cards, battle results, ranks, rewards, permissions, and future class changes.

For every RemoteEvent/RemoteFunction or client-triggered action:
- Validate player identity from the server-provided Player argument; never trust a client-supplied user ID.
- Validate ownership, distance, state, timing, eligibility, cooldowns, rate limits, and required items on the server.
- Validate types, bounds, and payload size. Reject unexpected/NaN/infinite values.
- Do not trust client-supplied price, reward, item rarity, damage, target ownership, or success flags.
- Keep authoritative game logic and secrets on the server. Never place API keys, private tokens, or service credentials in replicated/client files.
- Make purchases, ownership transfers, merging, and reward grants atomic/idempotent where possible. Protect DataStore writes, retries, session locks, schema migration, and duplicate requests.
- Add anti-spam/rate limiting and useful server-side audit logging without leaking private data.
- Respect Roblox policies, user safety, privacy and age-appropriate design.

Do not change existing permission/security behavior without approval. A security change requires focused tests and a second independent review.
