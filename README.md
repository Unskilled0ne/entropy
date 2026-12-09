> **Moved.** This guard is now `entropy` in [appsec-gates](https://github.com/Unskilled0ne/appsec-gates), alongside the other application-security guards and an AST scanner. This repository is archived.

# entropy

**Security tokens from a CSPRNG, not a predictable PRNG — proven both ways in CI by actually predicting the PRNG.**

`random` is a Mersenne Twister: fast, statistically excellent, and completely
predictable. Its internal state can be reconstructed from **624 consecutive
32-bit outputs**, after which every future output is known. Use it for a session
id or reset token and an attacker who harvests enough tokens predicts the next
one. `entropy` *performs* that attack — cloning the generator and predicting its
future output exactly — then shows the same attack failing against `secrets` (a
CSPRNG) — on every push.

```
observe 624 outputs of random.getrandbits(32) → clone → predict next 10  ─► exact match      → PREDICTABLE (the risk)
same clone attack on a secrets (CSPRNG) stream → predict next 10          ─► no match          → UNPREDICTABLE
secure_token(32)                                                          ─► 64 hex chars, unique → OK
```

## How it works

[`entropy.py`](entropy.py):

- **`clone_from_outputs(words)`** — the attack. It *untempers* each observed
  output to recover the raw Mersenne-Twister state words, loads them into a
  fresh `random.Random` with `setstate`, and returns a generator that now
  produces the victim's future outputs. The test confirms 10 predicted words
  match the victim's next 10 exactly.
- **`secure_token(nbytes)`** — the fix: `secrets.token_hex`, backed by the OS
  CSPRNG. There is no state to recover, so the same attack produces garbage.
- **`insecure_word(rng)`** — one Mersenne-Twister output, the kind of value an
  attacker harvests.

## Run it

Requires Docker.

```bash
bash tests/run_rng.sh
```

Expected tail:

```
 entropy csprng: 5 passed, 0 failed
```

## Layout

```
entropy.py            secure_token (CSPRNG) + insecure_word + clone_from_outputs (the attack)
tests/test_entropy.py the two-way proof (MT cloned and predicted, then CSPRNG resists; tokens well-formed)
tests/run_rng.sh      runs it in a pinned Python image
.github/workflows/    CI: the CSPRNG proof + shellcheck
```

## Limits (what this does and does not prove)

- **`random` is not "weak crypto" — it is no crypto.** The lesson isn't to seed
  it better or discard early outputs; it is to use `secrets` (or
  `os.urandom`) for anything an attacker must not predict: tokens, keys, nonces,
  salts, password-reset codes. Other languages have the same split
  (`java.util.Random` vs `SecureRandom`, `Math.random()` vs `crypto`).
- **The full-state recovery needs a 624-output window**, but partial prediction
  and seed-guessing attacks work with far less; "they can't collect 624 tokens"
  is not a safety argument.
- **Unpredictable is necessary, not sufficient.** A token must also be long
  enough (≥128 bits) and handled safely (not logged, scoped, expired). `secrets`
  gives you the randomness; the rest is still on you.
- **`clone_from_outputs`/`insecure_word` are a teaching device** — a textbook
  Mersenne-Twister untempering, shown so the risk is concrete, not a weapon for
  anything `secrets` wouldn't already defeat.

## License

MIT — see [LICENSE](LICENSE).
