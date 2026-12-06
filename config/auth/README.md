# ETERNA Authentication & DiceWare Wordlist

`words.txt` is the official **EFF Large Wordlist** published by the **Electronic Frontier Foundation** (licensed under CC-BY-3.0 US).

### Overview & Security
- **Modern replacement:** Designed specifically by the EFF to replace Arnold Reinhold's original 1995 Diceware list, eliminating archaic terms, homophones, typos, and offensive words.
- **Size & Entropy:** Contains exactly 7,776 words ($6^5$), matching a roll of 5 standard 6-sided dice. Each word provides $\log_2(7776) \approx 12.925\text{ bits}$ of cryptographic entropy.
- **Passphrase strength:** 4 words in PascalCase (e.g. `AbacusAbdomenAbidingZoom`) yield $\approx 51.7\text{ bits}$ of entropy ($7776^4 \approx 3.65 \times 10^{15}$ combinations).
- **Online brute-force protection:** Network brute-force against ETERNA Web Panel (`ttyd` port 9009) is mathematically infeasible (~1.15 million years at 100 req/s), further reinforced by Fail2ban and CrowdSec jails.
- **Upstream source:** [EFF Dice-Generated Passphrases](https://www.eff.org/dice)
