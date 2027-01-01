# SpinGlassGuard — Scoped Services & Micro-Gigs (v0.2)

Independent pseudonymous Solidity/Foundry builder (`Kleos`).
Repo: github.com/KleosAphthiton/spinglass-guard (MIT)
Contact: 0xkleos@proton.me · X: @kleosaphthiton_

All work is scoped fixed-fee. Payment in USDC on Base or Arbitrum to a self-custody wallet.
No custody, no admin keys, no % of TVL. Engineering deliverables, not a guarantee of security
and not an audit replacement.

## Offers

1. Foundry mainnet-fork exploit replay / PoC — $150–$400 flat (48–72h)
   Reproduce a specific exploit class against your vault/hook/config in Foundry, sanitized logs,
   gas numbers, 1-page writeup.

2. Runtime guard integration + calibration — $300–$800 flat (3–5 days)
   Wire SpinGlassGuard (coupled s1/s2 stress guard) into an ERC-4626 vault, v4 hook wrapper, or
   EVK HookTarget adapter; tune baseline/window/thresholds; deliver fork benchmark.

3. Foundry test suite (unit + fuzz/invariant) — $100–$350 flat (48–72h)
   Withdrawal/oracle bounds, dust/griefing paths, access checks; forge test --gas-report.

4. Lightweight threat-model / outflow-risk review — $150–$400 flat (48h)
   Static read focused on single-block oracle/outflow/griefing risks + concrete parameter/test
   recommendations. Not a full audit.

5. Off-chain stress monitor setup — $100–$300 setup + $150–$300/mo optional
   monitor_guard.py pointing at your guard address; alerts when cooling drops / H approaches crit.

## Scope rules

- Written scope before starting: deliverable, deadline, price, wallet.
- 50% upfront for >$150 or full prepay for <=$150; 50% on delivery.
- Public code stays MIT; client-specific calibration configs remain private.
- No claiming "audited", "unhackable", or audit replacement.
