# Context — one file per work iteration

Every finished task leaves one file here: `NN_name_of_feature.context.md`,
numbered in the order the work happened. Together with
[`AGENTS.md`](../../AGENTS.md) (operating rules) and
[`CONTEXT.md`](../../CONTEXT.md) (project handoff) this folder is the project's
memory: it is written so that a person or an agent with no memory of the
session can pick the work up without re-deriving it.

## Index

| # | File | What it covers |
| --- | --- | --- |
| 00 | [v0.0.1 baseline](00_v0.0.1_baseline.context.md) | what existed before the v0.0.2 cycle: the Linux-only release, the stack, the locked decisions, the five debts the cycle paid |
| 01 | [“Update engine” keeps the bundled tools](01_update_engine_keeps_bundled_tools.context.md) | a real bug fixed first, RED→GREEN: after an engine update the app looked for ffmpeg/ffprobe/deno next to the new yt-dlp (`engine::sibling_dir`) |
| 02 | [Windows pipeline and a readable CI report](02_windows_pipeline_and_ci_report.context.md) | the NSIS pipeline, smoke checks that run the packaged engine, checksum-verified fetch for all three OSes, the `ci-report` branch — and eight failed runs in order |
| 03 | [macOS universal DMG pipeline](03_macos_universal_dmg_pipeline.context.md) | the ffmpeg source for macOS and why, the universal build, the smoke check, signing hooks, why macOS 12 — and every failed attempt |
| 04 | [Licensing correction, docs, icon, release job, v0.0.2](04_licensing_docs_icon_release_v0.0.2.context.md) | GPL-2 → GPL-3 correction enforced by the pipelines, the `Release` job and its dry run, screenshots, branding, the three merged PRs |
| 05 | [The v0.0.2 tag, the failed Release job, handoff to v0.1.0](05_release_v0.0.2_and_handoff.context.md) | the tag and its run, why `Release` failed (the Linux artifact is nested), why 0.0.2 stays unreleased, the token episode, how the pull requests really came about, this context folder || 06 | [CI hygiene](06_ci_hygiene.context.md) | one run per push (no `pull_request` trigger), a concurrency group per ref, the automatic macOS re-queue and its nine stub scenarios, the v0.1.0 pre-flight |
| 07 | [Brand — Winch](07_brand.context.md) | the name and its evidence, `brand/brand.json` + `brand/logo.svg` + palette, the `check-brand.sh` gate and its allowlist, the 0.0.x data migration with ten temp-dir tests, PLAN v2 — and the four bundler-path assumptions only a real runner can confirm |
| 08 | [Platforms and settings schema v2](08_platforms_settings.context.md) | the platform profile table and the pure link classifier (P-1…P-7), settings schema v2 with the one migration function and the S-3 defaults table (S-1…S-5), the theme move into settings — and the two classifier bugs the tests caught |
| 09 | [Per-platform auth, proxy, error classifier](09_auth_network_errors.context.md) | cookie source per platform with the pure A-2 chain, migration and validation (A-1…A-11), proxy validation/masking/test-connection (X-1…X-6), the one error classifier with real-captured phrases and the E-1…E-5 UI/history wiring — plus what the `--simulate` probes could and could not verify (`docs/platforms.md`) |
| 10 | [Formats, files, metadata](10_formats_files.context.md) | the metadata-only preview command (M-2, 25 s + cancel), six output presets as a pure argv function (F-1…F-9 incl. the MKV rescue and the phase classifier), the template engine and triple-OS sanitizer (N-1…N-7), the `start_download` rewiring with typed folder/space outcomes, and the UI half: Downloads/Output settings sections, the outcome prompts, the async-command gate (U-7) and the real CSP with the thumbnail allowlist (V-2) |
| 12 | [The queue engine](12_queue_engine.context.md) | the persistent job queue (Q-1…Q-13): job model with the tested transition table, FIFO scheduler with concurrency and per-platform caps, pause/resume/cancel/retry, automatic retries (15 s/60 s) for the transient classes, the stall watchdog, `queue.json` recovery (running → paused, waiting → held), the per-job folder/space/cookie/live checks, job-keyed events with the legacy mirror for the transition — and the host/clock/runner seams that make every rule a state-machine test |
| 13 | [The queue UI](13_queue_ui.context.md) | the Download tab goes queue-first (PR 8's UI half): memoized job rows with the thumbnail hook, hold prose, retry countdown, N-7 prompt, E-1 error rows and the job menu, "Add to queue" (Q-1), collapsible batch headers (Q-2), the recovery banner (Q-11), the quit dialog (Q-10), the U-6 keyboard map — and the end-to-end removal of the legacy single-download path, the mirror replaced by the job-keyed log event |
| 14 | [The release job: manifest, mirror, notification](14_release_job.context.md) | the schema-1 manifest (R-5/R-6) built from verified artifacts + notes front matter and published to the `releases` branch, the previous-release trap (`gh release list`, not tags), the rehearsal that exercises the manifest on every push, the stub-verified S3 mirror + CDN purge and the optional landing dispatch (C-5…C-7, S3-1…S3-6) |
| 15 | [The Download tab preview](15_download_ui.context.md) | the link preview and its card (PR 6, built after the queue PRs by decision): 500 ms debounce with exactly one `fetch_metadata` in flight (newer link cancels + stale result dropped by requestId), the four states, thumbnail only through `fetch_thumbnail`, the real-maximum resolution picker (M-8), the playlist checklist with the >200 warning through `add_playlist` (M-5), the live refusal (M-6), the A-11 login warning, the 50-link in-memory cache (M-9), the U-2 layout with the three-step empty state — and the S-5 strings lint as a vitest gate, with the 16 pieces of prose it flushed out of the components |
| 16 | [The history store: capacity, cached thumbnails, safe deletion](16_history.context.md) | the PR 9 Rust half: the full H-2 entry model over ONE JSON array (0.0.x entries load with a `legacy-<index>` id, the platform inferred by the offline classifier, status/times derived), the 1,000-entry cap whose eviction deletes the app-data `thumbnails/<id>` cache files it was written to keep, `fetch_bytes` behind the allowlisted thumbnail door plus the fire-and-forget cache on job completion, the four async commands (batched `check_history_files`, records-only remove/clear, `delete_history_file` with the `TrashBridge` trait, the `trash` crate, permanent-only-with-`confirmed` and the typed `DeleteFileError`s) — and the honest gaps: platform-trash behaviour verified through the fake, not on real Windows/macOS desktops |
| 17 | [The live run before the tag and its five fixes](17_live_run_fixes.context.md) | the built AppImage driven on Xvfb against rutube.ru and youtube.com before the tag: a missing browser cookie store, a stale command snapshot, a finished row labelled Downloading, a recovered row without Resume, the wrong file size and proxy-less thumbnails — all fixed in PR #37 and re-run live; the record of what was and was not verified is `docs/verification.md` |

## How to add an iteration

1. Finish the task (gates green, CI read, merged or shipped — whatever "done"
   means for it).
2. Copy the structure of an existing file (02 is the fullest example) into
   `docs/context/NN_name_of_feature.context.md`, where `NN` is the next free
   two-digit number and the name is in `snake_case`.
3. Add the row to the index above.
4. Update `CONTEXT.md` (snapshot, work log, quirks, known issues) and
   `AGENTS.md` when a rule, a command or a gotcha changed.

## What a file contains

- a header table: iteration, branch, pull request, commit, merged, CI evidence,
  test counts;
- **the request** — what was asked, in the requester's words where it matters;
- **what was built** — files, commands, behaviour, with the exact names;
- **why it is built that way** — the alternatives and the reason they lost;
- **what went wrong** — every failed attempt, in order, with symptom, cause and
  fix; the failures are the expensive part of the knowledge;
- **evidence** — commit, pull-request and run links, test counts, log lines;
- **how to work with it** — the commands and the traps;
- **left open** — what was not done or not verified, stated as such.

Only verified statements belong here. Where something could not be verified,
the file says so instead of guessing.
