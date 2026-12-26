class_name LeaderboardConfig
extends RefCounted
## Everything that connects this game with its ranking on LASMA. This is the only file to change for
## another app or another key.

const URL: String = "https://lasma-web.vercel.app/api/leaderboard"
const APP_ID: String = "8182624d-d6bc-4cbd-ad5a-6fb4296ccb03"

## The write key from the console of LASMA. It starts with "lsk_".
##
## With NO_WRITE_KEY the game only reads the ranking and never sends a score. Every player can dig
## the key out of the exported game, above all out of the browser version. If somebody abuses it,
## make a new one in the console and export again.
const WRITE_KEY: String = "lsk_gwREAtc6fGsrkjHN754z6P3S1oIgx07Ai4KRgDage2s"
## Means "no key yet". Do not change or delete this line, the game compares the key with it.
const NO_WRITE_KEY: String = "YOUR_WRITE_KEY"

## LASMA refuses longer names.
const MAX_NAME_LENGTH: int = 30

## Players on one page. LASMA allows up to 100.
const PAGE_SIZE: int = 50
