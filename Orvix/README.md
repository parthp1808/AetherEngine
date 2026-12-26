# Orvix fork of AetherEngine

Orvix pins this fork's `orvix/main` instead of upstream so engine fixes can ship before an upstream release.
Everything here is meant to go upstream; this folder is the only Orvix-specific part.

## Branches

| Branch | What | Upstream |
| --- | --- | --- |
| `main` | Mirror of upstream `main`, untouched | — |
| `fix/eac3-short-frame-bridge` | E-AC-3 with fewer than six blocks per frame bridges instead of stream-copying (resume died with -11855) | PR candidate |
| `fix/decoder-refusal-skips-revive` | A -11855 "Cannot Decode" item death goes straight to the software rebuild instead of three revives | PR candidate |
| `feat/aetherctl-audio-index-lossless` | `aetherctl play --audio-index N --lossless-bridge` | PR candidate |
| `orvix/main` | Upstream release tag + a merge of every branch above + this folder. Orvix's `Package.swift` pins a commit here. | never |

Each fix branch starts from the upstream release tag, holds one focused change with its tests, docs and
`CHANGELOG.md` entry (upstream's CONTRIBUTING rules), and can be opened as a PR on its own. When upstream ships a
fix, drop its branch from the merge list.

## Taking a new upstream release

Merge the release tag; nothing is rebased and no branch needs a force push (7.86.0 was taken this way, 2026-12-25).

```bash
git fetch upstream --tags
git checkout orvix/main
git merge --no-ff <new-tag>   # conflicts: keep both sides, unless upstream now ships our fix (then take theirs)
```

The fix branches stay on the release they were written for. Rebase one onto the newest tag when its PR is opened
(`git rebase --onto <new-tag> <old-tag> <branch>`).

Then run both checks below before moving Orvix's pin.

## Checks

1. **Unit and integration suite** (about 9,000 tests, a few minutes). Judge it by the exit code:
   `swift test > /tmp/t.log 2>&1; echo "EXIT=$?"`
2. **Playback regression** (`Orvix/regress.sh`): plays every case through the whole engine headless with
   Orvix's load options (FLAC bridge, `vodStartsPromptly`) and checks it starts within its budget, the playhead
   moves, audio takes the expected route (stream copy or bridge) and no item died.
   ```bash
   Orvix/make-fixtures.sh                     # once: synthetic clips into ~/dev/local/aether-fixtures/synthetic
   swift build -c release --product aetherctl
   Orvix/regress.sh .build/release/aetherctl
   ```
   `Orvix/cases.tsv` holds the public synthetic cases. Real-media clips that reproduced field bugs stay out of git
   in `$AETHER_FIXTURES` (default `~/dev/local/aether-fixtures`) with their own `cases.tsv` in the same columns,
   which the script picks up when present. Add a case there for every playback bug fixed here.

Orvix's own real-engine playback tests (`OrvixPlaybackTests`) then run against the new pin as the last gate.
