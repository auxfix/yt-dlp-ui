# Winch — Project Context & Handoff

> **Purpose of this file:** everything another AI assistant (or human) needs to
> continue work on this project without re-deriving it. Written 2026-12-09,
> immediately after the first successful release (v0.0.1).
> For agent operating rules see [`AGENTS.md`](AGENTS.md); for locked product
> decisions see [`PLAN.md`](PLAN.md); for setup see [`README.md`](README.md);
> for one long-form file per work iteration see
> [`docs/context/`](docs/context/README.md).

---

## 1. Snapshot (current state)

| Item | Value |
| --- | --- |
| Version | **0.0.2** in the manifests (`package.json`, `src-tauri/tauri.conf.json`, `src-tauri/Cargo.toml`, lockfiles — keep all equal). 0.0.2 is **tagged but not released**; the next release is **v0.1.0** under the new name — [`ASSIGNMENT-v0.1.0.md`](ASSIGNMENT-v0.1.0.md) is the brief |
| Git HEAD | `main` = the v0.0.2 release commit `b8aa5f8` plus docs-only commits (#8 `ASSIGNMENT-v0.1.0.md`, then the `docs/context/` folder). Tag **`v0.0.2`** (annotated) sits on `b8aa5f8`, green on all five jobs ([run 48846587387](https://github.com/auxfix/yt-dlp-ui/actions/runs/48846587387), two macOS capacity retries). The PRs of this cycle (#4 Windows, #3 macOS, #7 licensing/docs/release) were fast-forward merged |
| Remote | `git@github.com:auxfix/yt-dlp-ui.git` (**SSH**, switched from HTTPS so pushes are non-interactive). **Rename pending:** the repo becomes `auxfix/winch` (B-15) once the brand PR is green — the coordinator runs `gh repo rename`, then `git remote set-url origin git@github.com:auxfix/winch.git` |
| Release | **v0.0.2 was never published.** Its tag run [48856471538](https://github.com/auxfix/yt-dlp-ui/actions/runs/48856471538) built and smoke-checked all four artifacts, then the `Release` job failed on a real bug (the Linux artifact is nested — §12, work log below). The owner's [`ASSIGNMENT-v0.1.0.md`](ASSIGNMENT-v0.1.0.md) makes **v0.1.0** the next release ("replaces the prepared but never released 0.0.2"); the tag stays because that assignment forbids deleting tags. Latest published release: [v0.0.1](https://github.com/auxfix/yt-dlp-ui/releases/tag/v0.0.1) |
| CI | one workflow (`.github/workflows/ci.yml`): Frontend + Rust gates and the **Linux, Windows and macOS** bundle pipelines on every push; a `v*` tag additionally runs **Release**; every run publishes its step logs to the `ci-report` branch |
| Tests | cargo **208/208**, vitest **70/70**, `cargo clippy --all-targets` clean, `tsc` clean, `bash scripts/check-brand.sh` OK |
| Brand | **Winch** (`winch`, `com.auxfix.winch`) — `brand/brand.json` is the single source of truth; `scripts/check-brand.sh` is a CI gate; full story in [`docs/brand.md`](docs/brand.md). The old name survives only in the B-14 allowlist places |
| OS targets | **Linux, Windows and macOS**, all first-class (macOS 12+; one universal DMG). Builds are unsigned — signing hooks are wired in CI |
| Iteration context | [`docs/context/`](docs/context/README.md) — one long-form file per work iteration (`NN_name_of_feature.context.md`), written when the task is done (AGENTS.md rule 14) |

---

## 2. What this project is

**Winch** is a small desktop GUI around [yt-dlp](https://github.com/yt-dlp/yt-dlp):
paste a URL from YouTube, Instagram, VK, Rutube or any other supported site →
pick mp3/video → live progress → file lands in the save folder. Personal-use MVP
that became a public repo; **v0.1.0** (in progress) broadens it to four
first-class platforms, a queue and richer output control —
[`ASSIGNMENT-v0.1.0.md`](ASSIGNMENT-v0.1.0.md) is the brief. The installer is **plug-and-play**: the whole engine set (yt-dlp
nightly, ffmpeg, ffprobe, deno) is bundled inside; nothing else to install.

Core UX flows:
- **Download tab**: URL input, mp3/video pills, live % / speed / ETA, live
  engine log (warnings/retries stream in real time), cookie-fallback banner.
- **History tab**: passive list of past downloads (✅/✖, mode icon, time).
- **Settings tab**: save path, cookie source (Chrome | None | cookies.txt
  file), engine override + version + "Update engine" (nightly → app-data).
- **Preflight**: on launch a health check verifies engine/ffmpeg/ffprobe/deno
  (including a `--version` identity probe — a file that exists but isn't
  yt-dlp is rejected); missing components block Download with fix hints.

---

## 3. Tech stack

- **Tauri v2** (Rust backend, system webview: WebKitGTK on Linux, WebView2 on
  Windows, WKWebView on macOS; CLI 2.12.3)
- **React 19 + TypeScript + Vite 8** (frontend; no router, no state lib — plain hooks)
- **vitest + Testing Library** (frontend tests, jsdom)
- **cargo test** (Rust unit tests live beside the code in `src-tauri/src/*.rs`)
- **reqwest 0.13 (blocking + default-tls/rustls)** for the engine updater
- Rust **edition 2024**; local toolchain rustc 1.93.1 (CI uses `stable`)
- Node 22

---

## 4. Repo map

```
src/                        React frontend
  App.tsx                   shell: topbar (brand + theme toggle), segmented tabs,
                            panels (ALL tabs stay mounted — in-flight state survives
                            switching), preflight banner, footer
  main.tsx                  imports App.css (was a real bug once: stylesheet unwired)
  App.css                   the whole design system (dark-first + [data-theme=light])
  components/
    DownloadTab.tsx         URL/mode/download UI, progress (throttled), engine log,
                            error + cookie-banner flows
    HistoryTab.tsx          history list; refetches on `active` prop flip
    SettingsTab.tsx         settings draft, cookie source, engine override/update
tests/                      vitest suites (app shell, download tab, history, cookie flow)
public/favicon.svg          favicon (the brand glyph; the Vite/Tauri placeholders are gone)
src-tauri/
  src/lib.rs                commands, DownloadEvent enum, engine resolution,
                            AppState, run() + kill-child-on-exit
  src/downloader.rs         build_args, progress/error/final-file parsers,
                            run_engine / run_engine_tracked (subprocess runner)
  src/engine.rs             which yt-dlp runs: user (app-data) > bundled > PATH,
                            and sibling_dir: where ffmpeg/ffprobe/deno come from
  src/health.rs             preflight: existence + exec-bit + --version identity probe
  src/history.rs            JSON history store (atomic writes, 200-entry cap)
  src/settings.rs           JSON settings store (atomic writes)
  src/updater.rs            nightly yt-dlp fetch: .part + verify + atomic rename
  engine/                   FETCHED binaries — gitignored except README.txt
                            (README.txt keeps the `engine/*` resource glob alive;
                            see §11 quirk #4). Never commit binaries here.
  tauri.conf.json           window, resources: ["engine/*"], csp: null, bundle config
  tauri.macos.conf.json     minimumSystemVersion 12.0, ad-hoc signingIdentity "-"
  tauri.windows.conf.json   NSIS: per-user install + branded header/sidebar images
  icons/                    generated from app-icon.svg (npx tauri icon)
  installer/                Windows NSIS artwork (header + sidebar, SVG source + BMP)
  capabilities/default.json core:default + dialog:default (opener removed)
scripts/
  fetch-engine.sh           engine fetcher per build OS (bash; checksum-verified)
  ci-step.sh                CI step wrapper: saved log + summary line + failure tail
  ci-smoke.sh               bundle smoke checks (linux | windows | macos)
  ci-release.sh             verifies artifacts, writes SHA256SUMS, publishes the release
.github/workflows/ci.yml    the whole CI: Frontend + Rust gates, Linux/Windows/macOS
                            bundle pipelines, Release (v* tags), CI report
.github/actions/ci-report/  composite action that uploads a job's step logs
.github/release-notes/      per-tag hand-crafted notes + screenshots (v0.0.1, v0.0.2)
licenses/                   gpl-3.0.txt, deno-MIT.txt
LICENSE                     MIT (yt-ui's own code)
THIRD-PARTY-LICENSES.md     full attribution + GPL source-availability offer
ASSIGNMENT-v0.1.0.md        the owner's brief for the next cycle: new name, v0.1.0, a separate landing repository
PLAN.md                     locked product decisions (v1 scope) + decision log
AGENTS.md                   operating rules for coding agents
CONTEXT.md                  ← this file
docs/context/               one long-form file per work iteration (README.md = index)
```

---

## 5. Commands

```bash
# frontend
npm install
npm run dev                  # vite only (browser; Tauri APIs absent — guard mentally)
npm run build                # tsc + vite build (the typecheck gate)
npx vitest run               # frontend tests (34)
npx tsc --noEmit             # types only

# backend (from src-tauri/)
cargo test                   # 77 tests
cargo clippy --all-targets   # must stay warning-free (CI uses -D warnings)

# engine binaries: one fetch per build OS (downloads are checksum-verified)
bash scripts/fetch-engine.sh linux      # or: windows (Git-Bash) / macos

# app
npm run tauri dev             # dev app (engine = bare yt-dlp on PATH)
npm run tauri build -- --bundles appimage,deb                             # Linux
npm run tauri build -- --target x86_64-pc-windows-msvc --bundles nsis      # Windows
npm run tauri build -- --target universal-apple-darwin --bundles dmg       # macOS

# reading a CI run without a token (step logs live on this branch)
git fetch origin ci-report && git show FETCH_HEAD:ci-report/index.md
git show FETCH_HEAD:ci-report/ci-report-linux/index.md     # per job

# CI helpers (what the workflow runs; usable locally on a built tree)
bash scripts/ci-step.sh <name> <cmd>…    # run a step with saved log + summary
bash scripts/ci-smoke.sh linux|windows|macos   # smoke-check built bundles
bash scripts/ci-release.sh               # publish from dist/ (needs GH_TOKEN)

# release — tag-driven, all inside ci.yml (README "Releases" has the flow)
# 1. bump version in package.json, src-tauri/tauri.conf.json, src-tauri/Cargo.toml
# 2. npm install (sync package-lock), cargo update -p yt-ui (sync Cargo.lock)
# 3. REQUIRED: .github/release-notes/vX.Y.Z.md (with a `<!-- pipelines -->` line
#    where the pipeline links go) and a vX.Y.Z/ dir with the screenshots
# 4. commit → wait for three green pipelines on main →
#    git tag -a vX.Y.Z -m "..." && git push origin vX.Y.Z
#    (re-pushing a tag is safe: the release is refreshed in place)
```

---

## 6. Locked decisions (do not re-litigate silently)

From `PLAN.md` + this project's history:

1. **Tauri v2**, React+Vite+TS frontend.
2. **Engine delivery = bundled** in the installer; "Update engine" downloads
   the newest **nightly** into app-data, which **overrides** the bundled copy.
   Bundled = baseline, app-data = fresher override. **The tools are resolved
   separately**: whichever yt-dlp runs, ffmpeg/ffprobe/deno come from the
   bundle (`engine::sibling_dir`).
3. **Cookies optional**: Chrome store by default → on cookie-shaped failure,
   retry **exactly once** without cookies → then surface the failure with the
   cookies.txt picker banner. Settings expose chrome | none | file.
4. **One download at a time**; Download disabled while running. **No cancel in
   v1** (stuck download = quit app; exit now kills the child — see §7 P1-4).
5. Video capped ≤1080p (`-S res:1080`); mp3 = yt-dlp default preset;
   `--impersonate chrome`; filename template `{title}`.
6. **Linux, Windows and macOS are all first-class** (changed 2026-12-11; was
   "Linux first, Windows deferred"). Three pipelines, every push; nothing
   merges or ships with one red. macOS ships one universal DMG, macOS 12+.
7. **Licensing**: app code MIT; bundled ffmpeg/ffprobe are **GPL-3.0-or-later**
   (`--enable-gpl --enable-version3` builds) run as **separate processes**;
   ffplay **excluded from bundles on purpose**; deno MIT; yt-dlp Unlicense. See
   `THIRD-PARTY-LICENSES.md` — don't change bundling without re-reading it,
   and never bundle a `--enable-nonfree` build (the pipelines enforce it).
8. **No `cargo fmt` gate** — the codebase is intentionally not rustfmt-formatted.
9. UI conventions: **all tabs stay mounted** (hidden via `hidden` attr) so
   in-flight download state survives tab switches; Settings/History **refetch
   on activation** (`active` prop).
10. **Every binary is checksum-verified at build time** against the SHA-256 its
    upstream publishes; a source without a checksum file is not a source.
11. **Unsigned builds are accepted for now**: Windows SmartScreen and macOS
    Gatekeeper show a one-time warning. Signing/notarization switch on when
    `APPLE_*` / `WINDOWS_CERTIFICATE` secrets exist (hooks are in `ci.yml`).

---

## 7. Session chronicle — what was built and why

Read newest-first; each entry: what happened → why → what it taught us.

### 7.1 Release v0.0.1 (the finale)
Release #4 **success** after three instructive failures (§11 has the details):
missing `nasm` on runners → empty `engine/*` glob broke the build script →
dash rejecting `pipefail`. Published with fancy template notes + auto commit
log. Tag is annotated with a release description.

### 7.2 Licensing & compliance (research-verified, not from memory)
- **yt-dlp**: The Unlicense (public domain) — fetched from the repo LICENSE.
- **FFmpeg**: LGPL-2.1+ by default, **but `--enable-gpl` builds are
  GPL-2.0-or-later for all of FFmpeg** (ffmpeg.org/legal.html). The fetch
  script uses `-gpl` assets → GPL governs. Compliance done via
  `licenses/gpl-2.0.txt` + source-availability/written-offer section in
  `THIRD-PARTY-LICENSES.md` + the separate-processes argument.
  > **Corrected 2026-12-11 (v0.0.2):** this bullet was wrong. The bundled
  > builds are *also* `--enable-version3`, which upgrades them to
  > **GPL-3.0-or-later** — `ffmpeg -L` says so. The license file was replaced
  > with `licenses/gpl-3.0.txt`, and the published v0.0.1 notes carry a
  > correction. See §7.8 and §14.
- **deno**: MIT, © 2018-2026 the Deno authors (`licenses/deno-MIT.txt`).
- **Rust tree**: 480 crates verified via `cargo metadata` — **zero copyleft**
  (all MIT/Apache/Unicode-3.0/Zlib/ISC/BSD/MPL-2.0/CDLA).
- **ffplay**: same GPL terms; excluded from bundles (fetch script previously
  swept it in on Windows via a `ff*` glob — fixed to explicit ffmpeg+ffprobe).
- App's own license: **MIT** (chosen as the sensible default; user-flagged).

### 7.3 CI/CD pipelines
- `ci.yml`: frontend job (vitest, tsc+build) + rust job (apt deps incl.
  **nasm**, cargo test, clippy `-D warnings`), rust-cache.
- `release.yml`: tag `v*` → gates → `bash scripts/fetch-engine.sh linux` →
  `tauri build --bundles appimage,deb` → notes (template `.github/release-notes/$TAG.md`
  if present + GitHub generate-notes API appended) → **idempotent** release
  create/edit (`gh release view` → edit+upload `--clobber`, else create).
  > **Superseded 2026-12-11 (v0.0.2):** `release.yml` is gone — the release
  > is a job in `ci.yml` that runs after the three bundle pipelines. See §7.8.

### 7.4 Full audit (P0–P3) and fixes — commit `5f1dbf1`
- **P0 TLS**: reqwest had `default-features = false` with NO TLS backend —
  every https call in `update_engine` was dead at runtime. Fixed with
  `default-tls` (0.13's name; `rustls-tls` was the 0.12 name).
- **P0 engine_version**: was a **sync** command (Tauri v2 runs sync commands
  on the **main thread**) spawning the engine unbounded → Settings open could
  freeze the whole UI forever on a bad binary. Now `#[command(async)]` +
  `health::probe_engine_version` (5 s timeout, kills hang).
- **P0 update_engine**: wrote non-atomically to the *preferred* engine path —
  a partial download would poison every later download. Now: `.part` file →
  probe + `looks_like_ytdlp` verify → atomic rename; `.part` removed on
  failure. Frontend: busy state, errors surfaced.
- **P1 orphans**: child process now registered in `AppState.child` and killed
  on `RunEvent::Exit`; ETXTBSY spawn retry bounded to 2 s.
- **P1 stores**: settings/history JSON written via temp+rename (readers can
  never see a half-written file — this was a real history-loss window);
  `Result` errors instead of swallowed I/O; poison-proof `lock()` helper.
- **P1 HistoryTab**: one-shot mount fetch → refetch on `active` (downloads
  finished this session now appear).
- **P2 IPC flood**: Progress events throttled in Rust (≥100 ms or ≥1 % delta);
  frontend also coalesces (leading edge instant, trailing ≤10/s).
- **P2 WebKit**: `WEBKIT_DISABLE_DMABUF_RENDERER=1` now applied **only on
  Wayland** (`WAYLAND_DISPLAY` set) — it cost rendering performance on X11.
- **P2**: health probe timeout 3 s→8 s; `parse_final_file` requires path shape;
  save/cookie errors surfaced in UI.
- **P3**: `tauri-plugin-opener` removed everywhere (unused).

### 7.5 UI performance overhaul (the "super laggy" fix)
The pretty CSS was the lag: two ~60vw `body::before/after` blobs with
`filter: blur(90px)` animated forever + `backdrop-filter: blur(14px)` on every
card re-blurring against the moving blobs = WebKitGTK CPU burn. Replaced with
static layered radial gradients; removed infinite sheen/box-shadow animations
(hover-only one-shots remain); masked gradient-border ring → inset highlight.
Frontend: progress state coalesced via refs; `Intl.DateTimeFormat` hoisted.
**Lesson: on Tauri/WebKitGTK, never animate `filter: blur()` layers or stack
`backdrop-filter` over animated backgrounds.**

### 7.6 The 636 MB push incident
Engine binaries (deno/ffmpeg/ffplay/ffprobe/yt-dlp) got committed; GitHub
rejected the push (100 MB/file limit). Fix: `.gitignore` + `git rm -r --cached`
+ `git filter-branch --index-filter` over `origin/main..HEAD` only (remote
never had the data; plain push worked afterwards). **`refs/original/` still
exists locally holding the old blobs (.git ≈ 354 MB)** — cleanup command in
§12. The fetch script + `engine/README.txt` keep this from recurring.

### 7.7 UI redesign (pre-audit)
Dark-first design system with light-theme toggle (persisted in localStorage,
pre-paint script in `index.html` prevents flash), app-shell layout (topbar +
segmented tabs + footer), gradient accents, glass surfaces (later de-glassed
for performance — §7.5).

### 7.8 v0.0.2 — three platforms, verifiable binaries (2026-12-11)
Started from a one-line brief ("Windows pipeline, macOS pipeline, plug and
play, check licensing, ship a release") that was then replaced by a formal
assignment: pre-flight first, no questions, one notification at the end,
and nothing tagged until all three pipelines are green.

- **A real bug fell out of reading the code before touching CI:** "Update
  engine" wrote yt-dlp into app-data and the app then looked for its tools
  next to it. Fixed first, RED→GREEN (PR 1, `engine::sibling_dir`).
- **Licensing was wrong, not outdated:** the docs called the bundled ffmpeg
  "GPL-2.0-or-later"; the binaries say "either version 3". Corrected
  everywhere, GPL-3.0 text shipped, and the pipelines now enforce it with
  `ffmpeg -L`.
- **The CI had to become observable before it could become green.** Step
  summaries are private without a token, so the reliable channel is a
  branch: every job saves its step logs and a `CI report` job pushes them to
  `ci-report` (with 30 runs of history). Public failure annotations turned
  out to be the fastest signal — a run whose name is the workflow *path*
  never parsed at all.
- **Nothing was believed until a runner said so.** On Linux the smoke
  helpers were run against the real engine set; the macOS fetch branch was
  run on Linux with `llvm-lipo`; the release script was dry-run against
  dummy artifacts and a stub `gh`. What only a real runner could tell: the
  `cmake` crate cannot drive Visual Studio 18, fixtures need `.exe`, macOS
  arm64 runners queue for minutes.
- **macOS has no ffmpeg from yt-dlp's builds.** The source was chosen by
  reading the binaries' load commands and embedded configuration, not by
  trusting a website — and the same reading showed the app cannot honestly
  claim macOS 11.

---

## 8. Conventions

- **Commits**: one-line summary, blank line, bullet body; conventional-ish
  prefixes in use: `fix(...)`, `perf(...)`, `ci(...)`, `feat(...)`, `chore(...)`,
  `docs`. Reference test counts in the body when they changed.
- **Tests RED→GREEN by habit**; every fix/feature carries its tests.
- **Gates must stay green**: cargo test, vitest, `clippy --all-targets`
  (warning-free), `tsc`. CI enforces test+clippy+build.
- **Cross-platform honesty**: engine/path/arg changes must be Windows-safe
  and macOS-safe (`cfg!(windows)` gates, `PathBuf` joins, fixtures named via
  `health::binary_name`). CI builds and tests all three OSes, but it does
  not click the GUI — say what you could not test by hand.
- **Engine binaries are never committed** (build-day inputs, gitignored).
- **Don't regenerate/commit engine assets**; commit script changes only.
- Frontend style: plain hooks, no added deps without justification; keep
  tabs-mounted + active-refetch shell conventions; CSS: no animated blur /
  perpetual expensive animations (see §7.5).

---

## 9. Event & command protocol (frontend ↔ Rust)

**Commands** (`invoke`): `get_settings`, `set_settings` (→ `Result<(),String>`),
`set_cookie_file` (→ `Result`), `get_history`, `start_download(url, mode)`,
`engine_version` (async, 5 s probe), `health_check` (async), `update_engine`
(async, verified atomic download).

**Events** (`download-event`), Rust `DownloadEvent` enum, serde camelCase + tag:
- `started { url }`
- `progress { pct, speed?, eta? }` — throttled ≥100 ms / ≥1 % in Rust
- `finished { ok, message, stderrTail, cookieIssue }`
- `log { line }` — narrative engine output (frontend caps display at 60 lines)

`cookieIssue: true` + failure → cookie banner with "Pick cookies.txt" (persists
via `set_cookie_file`, dismisses banner; cancel keeps it).

---

## 10. External references

- PLAN.md — locked v1 decisions, yt-dlp flags, cookie UX chain, milestones
- README.md — setup, building, releases, licensing, contributing rules
- THIRD-PARTY-LICENSES.md — attribution, GPL source offer, crate-tree summary
- Tauri v2 docs — especially "Calling Rust from the Frontend" (sync commands
  run on the main thread; `#[tauri::command(async)]` for anything blocking)

---

## 11. Environment quirks & lessons (hard-won — read before touching CI)

1. **GitHub ubuntu-22.04 runner image has NO `nasm`** (has cmake/ninja/perl/
   gcc). `aws-lc-sys` (rustls TLS backend, pulled in by reqwest's default-tls)
   needs it on x86_64; its `prebuilt-nasm` fallback is **Windows-only**. All
   Linux jobs `apt-get install nasm`; the macOS job `brew install`s it for
   the x86_64 slice of the universal build.
2. **Ubuntu's `/bin/sh` is dash** — `set -euo pipefail` dies with
   "Illegal option -o pipefail" (exit 2). `scripts/fetch-engine.sh` requires
   bash: shebang is `#!/usr/bin/env bash` and CI invokes `bash ...` explicitly.
   macOS `/bin/bash` is 3.2: no associative arrays, no `mapfile`, no `${x,,}`.
3. **tauri-build validates `bundle.resources` globs at compile time**: an
   empty/missing `engine/` dir fails the build script of ANY cargo command
   (`cargo test` included) with "glob pattern engine/* path not found".
   Fix: tracked `src-tauri/engine/README.txt` + `.gitignore` pattern
   `src-tauri/engine/*` + `!src-tauri/engine/README.txt` (git can't re-include
   files inside a fully-ignored directory).
4. **Tauri v2 threading**: sync `#[tauri::command]` runs on the **main thread**;
   `#[tauri::command(async)]` on a sync fn runs it on a separate task. Never
   spawn processes or do I/O that can block in a sync command.
5. **reqwest 0.13 feature names**: TLS = `default-tls` or `rustls` (the 0.12
   `rustls-tls` name is gone). `default-features = false` + no TLS feature =
   every https request fails at runtime, silently at compile time.
6. **Reading a run.** Since the evening of 2026-12-11 `gh` is installed and
   logged in on the dev machine (keyring, scopes `repo`/`workflow`/
   `read:org`/`gist`): `gh run list`, `gh run view <id> --log-failed`,
   `gh run rerun <id> --failed`, `gh pr edit`. Until then there was no
   credential at all, and this is what still works without one (logs need
   repo admin):
   - `GET /repos/{o}/{r}/commits/{sha}/check-runs` → job status/conclusion.
   - `GET /repos/{o}/{r}/check-runs/{id}/annotations` → **public, and it
     carries the one error line that matters** ("Unrecognized named-value:
     'job'", "Process completed with exit code 101"). Scratch tool:
     `/tmp/ytui-scratch/runs.py <repo> <sha>…` (recreate from this note).
   - Full step logs: every job writes them through `scripts/ci-step.sh`, and
     the `CI report` job pushes them to the `ci-report` branch — root = the
     newest run, `ci-report/history/<run-id>/` = the previous 30.
     `git fetch origin ci-report && git show FETCH_HEAD:ci-report/index.md`.
   - Unauthenticated API limit is 60 requests/hour: one call per commit, one
     per failed job; never poll in a tight loop.
7. **This machine**: `gh` CLI since 2026-12-11 evening (keyring login as
   `auxfix`; before that none); git remote is SSH (key authorized for
   `auxfix`); pushes are non-interactive. `grep` is **ugrep** (different
   option parsing — always `grep -q -- "$pattern"`), `lipo` is `llvm-lipo`.
   ZCode's shell exports `ARGV0`, which breaks the Volta and rustup shims:
   `unset ARGV0;` before `node`/`npm`/`cargo`. Docker exists but the socket is
   permission-denied for this user.
8. **WebKitGTK perf**: see §7.5 — static backgrounds, no animated blur,
   no `backdrop-filter` over animated content.
9. **A run whose name is the workflow file path** (`.github/workflows/ci.yml`
   instead of `CI`) did not parse: no jobs, no check runs, no report, and the
   error is not in the API. Review the YAML against the context rules first:
   a workflow-level `env:` may only use `github`/`secrets`/`inputs`/`vars`
   (not `runner.temp`), and an action's input `description` is evaluated too
   (`${{ job.status }}` there invalidates the whole manifest and every job
   fails while loading it).
10. **ffmpeg/ffprobe take `-version`, not `--version`** (yt-dlp and deno take
    `--version`), and piping their output into `head -1` kills them with
    SIGPIPE under `pipefail` — they write the banner line by line. Capture
    whole, trim after.
11. **The repo's `.gitignore` has `*.log`**: `git add` of a directory of logs
    silently adds nothing. The CI report publish uses `git add -f`. And
    `actions/upload-artifact` skips dotfiles by default — the job status is
    kept in `.status`, so the upload needs `include-hidden-files: true`
    (every report said "unknown" before that).
12. **`windows-latest` carries Visual Studio 18** (MSVC 14.5x). cmake-rs
    0.1.54 panics inside aws-lc-sys's build script ("Visual studio version
    detected but this crate doesn't know how to generate cmake files for
    it") — the lockfile is on 0.1.58. The public annotation for this is only
    "exit code 101"; the reason was in the report's `cargo-test.log`.
13. **ffmpeg.martin-riedl.de answers HEAD requests 404 about half the time**
    and 404s a few seconds' worth of requests when queried in quick
    succession. Resolve its redirect with a plain GET (`-w '%{redirect_url}'`,
    no `-L`), and fetch with `--retry-all-errors`. Its checksum file sits
    next to the *final* URL, not the redirect.
14. **macOS arm64 runners are scarce.** Around 17:00 UTC only one of three
    attempts got a runner; the others were cancelled after eight minutes of
    queueing ("The job was not acquired by Runner of type hosted even after
    multiple attempts"). A cancelled attempt is not a code failure: re-run
    just that job inside the same run with `gh run rerun <id> --failed`, and
    keep doing so until a runner is acquired (do not change code). Before
    `gh` was available the same commit was re-run by pushing throwaway
    branches at it — do not go back to that: every pushed branch is a full
    extra run, and two full runs while a pull request is open for it (`push`
    and `pull_request` both trigger), which competes for the same scarce
    runners. Those throwaway branches also showed up as pull requests: on
    2026-12-11 the owner opened one by hand for every branch on the remote
    (deleting the head branch closes it).
    A macOS iteration is 25–30 minutes wall clock; validate everything that
    can be validated on Linux first (`llvm-lipo`, `llvm-objdump --macho`).
15. **Tests that name engine binaries must go through `health::binary_name`**:
    `sibling_dir` looks for `ffmpeg.exe` on Windows; fixtures written as
    plain `ffmpeg` pass on Linux and fail on the Windows runner.
16. **`vtool -show-build` prints a `version` line in every block** — the
    *linker's* version (`LD 1267.x`) inside `LC_BUILD_VERSION`, a source
    version in `LC_SOURCE_VERSION`. Only `minos` (build version) and the
    `version` of `LC_VERSION_MIN_MACOSX` are deployment targets. The first
    macOS run failed with "yt-ui needs macOS 1267.0". The awk in
    `ci-smoke.sh` is tested against real Mach-O load commands (see the
    scratch harness described in the PR 3 work-log entry).

---

## 12. Known issues & cleanup candidates

| Item | Detail | Action |
| --- | --- | --- |
| Builds are **unsigned** | Windows SmartScreen and macOS Gatekeeper show a one-time "unknown publisher" warning | nothing to code: signing/notarization hooks are in `ci.yml` and switch on when `APPLE_*` / `WINDOWS_CERTIFICATE` secrets exist |
| Windows and macOS GUI never launched by a human | the pipelines install/mount the artifact and run the *packaged engine* from it, not the windowed app | hand-test on real machines (§13.1) |
| macOS floor is 12.0 | the macOS ffmpeg/ffprobe and deno builds declare a 12.0 deployment target, so `LSMinimumSystemVersion` is 12.0 | accepted and documented (README, release notes) |
| Intel Mac ffmpeg stops getting releases | ffmpeg.martin-riedl.de ends Intel **release** builds in January 2027 (snapshot builds continue) | find a new Intel source, or build ffmpeg in CI, before then (§13.4) |
| `update_engine` has no timeout and no checksum | the updater downloads the nightly from a moving `latest` URL and only verifies that the file runs as yt-dlp | verify against the nightly `SHA2-256SUMS` (the fetch script already does) and add a timeout |
| `update_engine` concurrency | frontend disables the button, but no backend guard against two concurrent invokes | low risk; could add an `AtomicBool` like `running` |
| Cookie mode `file` with no file picked | `cookie_file` is empty, so the download silently falls back to Chrome cookies as if the mode were `chrome` | validate in Settings, or treat as `none` |
| ~~`Release` failed on every tag~~ | `dist-linux` was nested (`appimage/`, `deb/`), so `ci-release.sh` found 0 AppImages (run 48856471538) | fixed in the v0.1.0 CI-hygiene PR: flat staging upload, nest-tolerant script, and a **Release rehearsal** job on every branch push |
| Probe tests under load | `real_ytdlp_override_passes_verification` flakes ~2-3/10 on the dev machine **even unsaturated** (seen again 2026-12-11 during the brand PR: "engine did not answer --version" from a `#!/bin/sh; echo` stub despite the 8 s probe timeout; also fails on a bare `cargo test health::` loop); never in CI so far | diagnose the probe spawn/timeout path as its own RED→GREEN pass; re-run the gate when it hits |
| Node 20 actions | `checkout@v4`, `setup-node@v4`, `upload-artifact@v4`, `download-artifact@v4` warn "Node.js 20 is deprecated … forced to run on Node.js 24" | move to the Node 24 majors before the forced mode ends (§13.5) |
| `refs/original/` + 354 MB .git | pre-rewrite backup ref from the filter-branch incident still holds the 636 MB binary blobs | After confirming history is fine: `git update-ref -d refs/original/refs/heads/main && git reflog expire --expire=now --all && git gc --prune=now` |
| `vite.config.ts` TS diagnostic | `watch` not in `UserConfigExport` (vitest v5 typing) — pre-existing, build passes anyway | fix typing if desired (e.g. `defineConfig` from `vitest/config`) |
| `act(...)` warnings in app.test.tsx | HistoryTab async fetch resolves outside act — pre-existing, cosmetic | wrap or ignore |
| `csp: null` | no Content-Security-Policy (Tauri warns) | deliberate for now; revisit before any remote content |

Resolved in v0.0.2 (kept here so nobody re-opens them): stale `ffplay`
in `src-tauri/engine/` (the fetch script now deletes it), unverified
downloads (every fetch is checksum-checked), "Windows release deferred",
`release.yml` as a second workflow.

---

## 13. Backlog / next steps (suggested order)

**Before anything is tagged:** a green **Release rehearsal** on that exact commit. It has run on every branch push since the v0.1.0 CI-hygiene PR — it downloads the real artifacts and runs `ci-release.sh` with `RELEASE_DRY_RUN=1`.

1. **Hand-test the released artifacts**: Windows 10/11 (SmartScreen → run →
   real mp3 + video download), macOS Apple Silicon (Gatekeeper → "Open
   anyway"), and an Intel Mac if one is available. CI proves the packaged
   engine runs; it cannot prove the window opens.
2. **Code signing + notarization**: add the repository secrets; the workflow
   is ready. Verify with `codesign -dv --verbose=4` and `spctl -a -vv`.
3. **Updater hardening**: verify the nightly against `SHA2-256SUMS`, add a
   network timeout, guard against concurrent invokes.
4. **macOS Intel ffmpeg source before January 2027** — a new binary source
   with checksums, or build from source in the macOS job.
5. **Bump the actions to their Node 24 majors** (one PR, all three pipelines
   green on its head).
6. **Stop running every push twice while a pull request is open** (`push` and
   `pull_request` both trigger the whole workflow, macOS included), and add a
   `concurrency` group per ref that cancels a superseded run — amended
   commits left several full runs queued for the scarce macOS runners. One
   workflow PR, three green pipelines on its head.
7. **v0.0.3 candidates** (deferred by PLAN, not forgotten): cancel button
   (child handle already tracked — kill is half the work), quality/bitrate
   picker, playlists/queue, Firefox cookies.
8. Housekeeping from §12 (`refs/original` cleanup, `vite.config` typing).

---

## 14. License facts (verified 2026-12-11 — re-verify if bundling changes)

- yt-dlp → **Unlicense** (public domain). Nightly assets from
  `yt-dlp/yt-dlp-nightly-builds` (repo has no license file; assets are yt-dlp).
- ffmpeg/ffprobe → **GPL-3.0-or-later**. Every bundled build is configured
  `--enable-gpl --enable-version3` (FFmpeg is LGPL-2.1+ by default, GPL-2.0+
  with `--enable-gpl`, GPL-3.0+ with `--enable-version3`), with
  `--disable-libfdk-aac` and no `--enable-nonfree`. Verified from the
  binaries, not from memory: `ffmpeg -L` prints "either version 3 of the
  License", and the build configuration is embedded in each binary. The
  smoke check (`ci-smoke.sh`) enforces it on every build.
  - Linux/Windows: `yt-dlp/FFmpeg-Builds` (`-gpl` variants).
  - macOS: `ffmpeg.martin-riedl.de` release builds (arm64 + amd64), joined
    with `lipo`; signed, linked against system libraries only, 12.0
    deployment target. The v0.0.1-era "GPL-2.0-or-later" statement was wrong
    for all three sources.
- ffplay → same GPL terms, **not bundled** (fetch script deletes it).
- Microsoft Edge WebView2 bootstrapper (Windows installer only) → Microsoft
  proprietary, redistributable; the runtime itself is downloaded at install
  time, not shipped.
- deno → **MIT** (© 2018-2026 the Deno authors).
- AppImage runtime (AppImageKit) → MIT. NSIS → zlib/libpng.
- Tauri → MIT OR Apache-2.0. React → MIT. Rust tree → 480 crates, all
  permissive, no copyleft.
- yt-ui itself → **MIT**.

---

## Pre-flight

Pre-flight for the **v0.0.2 assignment** (Windows + macOS pipelines, Update-engine
fix, GPL-3.0 correction, release). Run **2026-12-11 15:14:34 UTC** (18:14 MSK)
on `main` @ `6845eda`, before any code was touched.

| # | Check | Result | Evidence |
| --- | --- | --- | --- |
| 1 | SSH greeting, no prompt | PASS | `Hi auxfix! You've successfully authenticated` (BatchMode) |
| 2 | ssh-agent key loaded | PASS | 3 identities, incl. `SHA256:ffp5LkKK… auxfix@auxfix` (ED25519) |
| 3 | Repo at starting state | PASS | HEAD `6845eda` on `main`, 0 dirty files, tag `v0.0.1` → `c9d3028` |
| 4 | Origin is SSH | PASS | `git@github.com:auxfix/yt-dlp-ui.git` |
| 5 | Baseline gates green | PASS | `npm ci` ok · vitest 34/34 · `npm run build` ok · cargo 71/71 · clippy `--all-targets -- -D warnings`, 0 warnings |
| 6 | Bundled engine present | PASS | yt-dlp `2026.10.10.233141` · ffmpeg/ffprobe `N-127654-g7045cc9b80-20261018` · deno `2.9.7` |
| 7 | Giveaway window active | PASS, by the clock | 18:14 MSK Fri 2026-12-11 is inside the stated usage window (18:00 MSK Dec 11 → 04:00 MSK Dec 14); account is `zai-start-plan` (Start Plan) |
| 8 | Screenshot tooling | PASS | `spectacle`, `convert`, `rsvg-convert` on PATH |
| 9 | ARGV0 shim | PASS | `unset ARGV0; node --version` → v22.21.1, `cargo --version` → 1.93.1 |
| 10 | CONTEXT.md / AGENTS.md | PASS | both exist and are writable |

How the checks were run:

- **Check 5 — the literal command does not fit this repo.** The repo is
  npm-based (`package-lock.json`, no `test` script): there is no
  `pnpm-lock.yaml`, and `pnpm` is only an uninstalled Volta shim. The four
  gates were run with the commands from `AGENTS.md` (`npm ci` is the
  frozen-lockfile install, `npx vitest run` the test command), which is what
  the pass condition ("matches the baseline") refers to.
- **Check 7 — the Settings card itself could not be viewed.** The agent has
  no way to see the ZCode UI; the result rests on the stated usage window and
  the account label. Watch-out: the session's model label flipped from
  `GLM-5.4` to `GLM-5.3-Flash` at the moment the assignment was pasted
  (18:04 MSK) — if the pack is GLM-5.4-only, tokens after that point may not
  draw from it.
- **No pull-request objects are possible.** There is no `gh`/token on this
  machine and the Actions token is not allowed to open PRs either (probe on
  2026-12-11: zero PRs exist). Per the assignment, each PR is a branch that
  is CI-verified green on its head and then fast-forward merged over SSH;
  the PR description lives in the commit message and in the work log below.
- **Step summaries are not readable without a token.** The public check-runs
  API returns `output.summary: null` for Actions jobs and the job page says
  "Sign in to view logs"; only conclusions and annotations are public. The
  pipelines therefore also publish a report to the `ci-report` branch (see
  work log).
- **Stray state from before the assignment:** branch `wip/pipelines-probe`
  (`aa70d00`) was pushed at 17:06 MSK, about an hour before the assignment
  arrived. It holds a temporary probe workflow (triggers only on `wip/**`,
  never merges); it is deleted once its findings are recorded.
- The `ARGV0` shim is only needed in the ZCode shell on this machine; GitHub
  runners do not export it, so the workflows do not unset it.

---

## Pre-flight — v0.1.0

Pre-flight for [`ASSIGNMENT-v0.1.0.md`](ASSIGNMENT-v0.1.0.md) (rename to
**Winch**, v0.1.0, a landing repository). Run **2026-12-11 20:09:24 UTC**
(23:09 MSK) on `docs/context-folder` @ `de2351c` (pull request #9, a
fast-forward of `main`), before any v0.1.0 work.

| # | Check | Result | Evidence |
| --- | --- | --- | --- |
| 1 | `gh` logged in | PASS | account `auxfix` (keyring); scopes `gist`, `read:org`, `repo`, `workflow` |
| 2 | SSH push without a prompt | PASS | `Hi auxfix! You've successfully authenticated`; 3 identities in the agent |
| 3 | Repo syncs cleanly | PASS | fetch ok; `merge --ff-only origin/main` "Already up to date"; HEAD `de2351c`, a descendant of `b8aa5f8`; 0 dirty files |
| 4 | Baseline gates | PASS | `npm ci` ok · vitest **34/34** (4 files) · `npm run build` ok · cargo **77/77** · clippy `--all-targets -- -D warnings`, 0 warnings |
| 5 | Bundled engine runs | PASS | `fetch-engine.sh linux` ok (checksum-verified): yt-dlp `2026.12.10.232943`, ffmpeg/ffprobe `N-129784-gdbae3e20a8-20261210`, deno `2.9.9` |
| 6 | Landing name free | PASS | `gh repo view auxfix/winch-site` → "Could not resolve to a Repository" |
| 7 | A name passes §5.2 | PASS — **Winch** | GitHub `Winch in:name`: 1 563 repositories, none a downloader (`winchecksec` ★621, `winchrome` ★511, `WinchRack_Type2` ★132, `winchan` ★53, `WinchRack` ★43); `winch downloader`, `winch youtube`, `winch audio in:name`: 0; web ("Winch" app / downloader / video): only unrelated winch-gadget apps, an ASO tool, a WSL distro |
| 8 | Screenshot tooling | PASS | `spectacle`, `convert`, `rsvg-convert` |
| 9 | App builds and launches | PASS | `yt-ui_0.0.2_amd64.AppImage`, 322 320 888 bytes; still running after 12 s on Xvfb `:99` with an isolated config |
| 10 | Platform reachability | recorded | **direct:** vk.com 302, rutube.ru 403, YouTube no answer within 15 s, Instagram no answer. **through the local proxy `socks5h://127.0.0.1:10808`, which was already running:** YouTube 200, Instagram 302, vk.com 302, rutube.ru 200. YouTube and Instagram are reachable for verification only through that proxy (never installed or reconfigured) |
| 11 | Mirror secrets | none, as expected | `gh secret list` → empty |

How the checks were run:

- **Check 3 ran on the docs branch**, not on `main`: its commit is pull
  request #9 (the context folder), still waiting for its pipelines; it is a
  fast-forward of `main`. Repeated on `main` right after that merge.
- **Check 7** ran the GitHub search with `-X GET` (`gh api -f` alone would
  POST). The evidence is repeated in `docs/brand.md` (PR 2).
- **Token pool:** the run started at 20:09 UTC; the owner started it knowingly.

---

## Work log — v0.0.2

Progress of the 2026-12-11/12 assignment. One entry per PR; the entry is
written when the PR is prepared and completed with its CI link after the
run on the PR head has finished.

### PR 1 — an updated or overridden yt-dlp keeps using the bundled tools

Merged to `main` as `17532e9` before any pull request existed on the repository.

- **Branch:** `pr/1-update-engine-siblings` · **Fixes:** US-1.4 (an
  "Update engine" must not break downloads).
- **Bug:** `resolved_engine` treated the engine's parent directory as the
  home of ffmpeg/ffprobe/deno for every origin. "Update engine" writes only
  `yt-dlp` into app-data, so the next health check looked for the tools
  there: a false "Missing components" block on every launch after an update,
  and downloads started with `--ffmpeg-location <app-data>` and no deno on
  PATH (yt-dlp reports `exe versions: none` / `JS runtimes: none`).
- **Fix:** `engine::sibling_dir` resolves the tools' directory separately
  (`src-tauri/src/engine.rs`): a real bundle always wins; the engine's own
  directory is used only when it carries the tools itself (dev checkout,
  self-contained override); a broken bundle is still named, so the health
  check points at the missing file. The PATH fallback (dev without
  resources) is unchanged.
- **RED → GREEN:** `cargo test layout_tests` against the old behaviour failed
  3 of 6 — `updated_engine_keeps_the_bundled_siblings`,
  `lone_override_falls_back_to_the_bundle`,
  `broken_bundle_is_named_as_the_missing_location` — each with
  `left: Some(<engine dir>) right: Some(<bundle>)`; after the fix 6 of 6.
- **Gates:** cargo 77/77 (71 + 6) · clippy clean · vitest 34/34 · build ok.
- **Also:** `ci.yml` runs on every branch now, so each PR head gets a run
  before its fast-forward merge.
- **CI:** green on the PR head `17532e9`
  ([run 48812657414](https://github.com/auxfix/yt-dlp-ui/actions/runs/48812657414))
  and on `main` after the merge
  ([run 48815255332](https://github.com/auxfix/yt-dlp-ui/actions/runs/48815255332)).
  Fast-forward merged.

### PR 2 — Windows pipeline, real smoke checks, a readable CI report

Pull request [#4](https://github.com/auxfix/yt-dlp-ui/pull/4) (head `pr/2-windows-pipeline`).

- **Branch:** `pr/2-windows-pipeline` · **Advances:** US-5.3 (pipelines),
  US-6.2 (verifiable binaries).
- **Windows job** (`windows-latest`): npm ci, vitest, `cargo test`, checksum-
  verified engine fetch (Git-Bash), optional certificate import
  (`WINDOWS_CERTIFICATE` + `WINDOWS_CERTIFICATE_PASSWORD` →
  `certificateThumbprint` via `--config`), `tauri build --target
  x86_64-pc-windows-msvc --bundles nsis`, smoke check, artifact upload.
- **Smoke checks** (`scripts/ci-smoke.sh`): the artifact exists, is ≥ 50 MB
  and of the right type; then the *packaged* engine runs — the AppImage is
  extracted and the `.deb` installed (Linux), the NSIS installer is installed
  silently `/S` (Windows) — and the bundled ffmpeg is proven to be the
  GPL-3.0-or-later build (`ffmpeg -L`: version-3 license text,
  `--enable-gpl --enable-version3`, no nonfree).
- **Readable CI without a token:** `scripts/ci-step.sh` saves each step's log
  and a failure tail; the `ci-report` composite action uploads them; the
  `CI report` job publishes them to the `ci-report` branch (root = newest
  run, `history/<run-id>/` = the previous 30).
- **`scripts/fetch-engine.sh` rewritten** for all three OSes: one download at
  a time, each verified against the upstream SHA-256 (hard failure on
  mismatch), bash 3.2-safe, stale `ffplay` deleted.
- **What the first real runs taught** (every item below failed a run):
  workflow-level `env:` cannot use `runner.temp`; an action input
  `description` cannot use `${{ job.status }}`; `*.log` is gitignored, so
  the report needs `git add -f`; ffmpeg/ffprobe take `-version` and die of
  SIGPIPE when piped into `head -1`; the engine layout tests wrote `ffmpeg`
  where Windows needs `ffmpeg.exe`; cmake-rs 0.1.54 cannot drive Visual
  Studio 18 on `windows-latest` (now 0.1.58); upload-artifact drops the
  `.status` dotfile unless asked not to. Details in §11.9–11.15.
- **CI:** green on the PR head `0577858`
  ([run 48831612000](https://github.com/auxfix/yt-dlp-ui/actions/runs/48831612000)):
  Frontend, Rust, Linux bundle (AppImage 294 MB, `.deb` 235 MB — engine ran
  from the extracted AppImage and from the installed `.deb`) and Windows
  bundle (`yt-ui_0.0.2`-layout installer 156 MB, installed silently per
  user; yt-dlp/ffmpeg/ffprobe/deno ran from `<install>\engine`; ffmpeg
  license verified). Fast-forward merged to `main`. A follow-up commit
  `a9c183e` (the report now carries each job's status) was run again on its
  own head: green again, all jobs ([run 48838306008](https://github.com/auxfix/yt-dlp-ui/actions/runs/48838306008); the pull-request run 48839675929 was green too). `main` is green at `0577858`
  ([run 48835127308](https://github.com/auxfix/yt-dlp-ui/actions/runs/48835127308)).

### PR 3 — macOS universal DMG pipeline

Pull request [#3](https://github.com/auxfix/yt-dlp-ui/pull/3) (head `pr/3-macos-pipeline`).

- **Branch:** `pr/3-macos-pipeline` · **Advances:** US-5.3, US-6.2.
- **macOS job** (`macos-latest`, arm64): both Rust targets, `nasm` via brew,
  npm ci, vitest, `cargo test`, engine fetch, `tauri build --target
  universal-apple-darwin --bundles dmg`, ad-hoc `codesign` on the DMG, smoke
  check, artifact upload.
- **macOS ffmpeg source:** yt-dlp's FFmpeg-Builds publishes no macOS builds
  and `eugeneware/ffmpeg-static` is `--enable-nonfree` (never a candidate);
  the release channel of ffmpeg.martin-riedl.de is used. Verified from the
  downloaded binaries before choosing it: `--enable-gpl --enable-version3`,
  no nonfree, no `libfdk-aac`, linked against `/usr/lib` system libraries
  only, both slices signed.
- **Smoke check:** `hdiutil verify`; mounted read-only at a fixed mount
  point; the app and all four engine binaries are universal
  (`lipo -info`); no binary needs a newer macOS than declared (`vtool
  -show-build`, both the `minos` and the older `version` key, against
  `LSMinimumSystemVersion`); `codesign --verify --deep --strict`; the
  ffmpeg license check; every engine binary runs from
  `Contents/Resources/engine`.
- **macOS 12, not 11:** the macOS ffmpeg/ffprobe and deno builds declare a
  12.0 deployment target (yt-dlp: 10.13 / 11.0), so `minimumSystemVersion`
  is `12.0` and the smoke check keeps metadata and binaries consistent.
- **What the first real macOS run showed** (run of `d6d3e52`, report kept
  under `ci-report/history/48833639644/`): on a real Mac all checksums
  verify and the fetch produces the four universal binaries (byte sizes
  identical to the Linux dry-run), `cargo test` passes 77/77, Tauri builds
  `yt-ui_0.0.2_universal.dmg` (242 MiB) ad-hoc signed and skips notarization
  as designed — and the smoke check stopped on its own parsing bug ("yt-ui
  needs macOS 1267.0": see §11.16). The awk is now tested against
  reconstructed `vtool` output built from the real Mach-O load commands of
  yt-dlp, ffmpeg and deno plus a main binary with a tool version.
- **Signing hooks:** `APPLE_CERTIFICATE` / `APPLE_CERTIFICATE_PASSWORD` /
  `APPLE_SIGNING_IDENTITY` (+ `APPLE_ID` / `APPLE_PASSWORD` /
  `APPLE_TEAM_ID` for notarization) are exported to the build step only when
  the secrets exist; otherwise ad-hoc.
- **CI:** green on the PR head `2856a13`
  ([run 48838490791](https://github.com/auxfix/yt-dlp-ui/actions/runs/48838490791)) —
  all six jobs, macOS included:
  `SMOKE macos: OK — yt-ui_0.0.1_universal.dmg (253 MB) · hdiutil verify: passed
  · app + 4 engine binaries: universal (x86_64 + arm64) · yt-ui: macOS 12.0+ ·
  yt-dlp: macOS 11.0+ · ffmpeg: macOS 12.0+ · ffprobe: macOS 12.0+ · deno:
  macOS 12.0+ · declared minimum: macOS 12.0 · codesign --verify --deep
  --strict: passed · yt-dlp 2026.12.10.232943 · ffmpeg/ffprobe 9.1 · deno
  2.9.9 · ffmpeg license: GPL-3.0-or-later (--enable-gpl --enable-version3,
  no nonfree)`. Fast-forward merged.
  Getting there took five attempts at two commits: three macOS jobs were
  cancelled by runner capacity, one failed on the parsing bug above.

### PR 4 — licensing correction, docs, icon, release job, version 0.0.2

Pull request [#7](https://github.com/auxfix/yt-dlp-ui/pull/7) (head `pr/4-licensing-docs-release`).

- **Branch:** `pr/4-licensing-docs-release` · **Advances:** US-6.1
  (licensing), US-5.4 (release), US-7 (docs).
- **Licensing:** `licenses/gpl-2.0.txt` replaced by `licenses/gpl-3.0.txt`
  (the binaries were `--enable-version3` builds all along);
  `THIRD-PARTY-LICENSES.md` rewritten for three sources and three OSes
  (incl. the WebView2 bootstrapper in the Windows installer) with a
  correction callout; README and PLAN corrected; the release job corrects
  the published v0.0.1 notes once.
- **Release:** `release.yml` deleted; `ci.yml` gained the `v*` tag trigger
  and a `Release` job that needs all three pipelines and runs
  `scripts/ci-release.sh` (verifies exactly one artifact per OS and ≥ 50 MB
  each, writes `SHA256SUMS`, assembles `.github/release-notes/<tag>.md` +
  pipeline links + auto commit log, publishes idempotently, verifies what is
  published).
- **Release notes** `.github/release-notes/v0.0.2.md` with three real
  screenshots of the app (Download / History / Settings) in
  `.github/release-notes/v0.0.2/`, per-OS install notes (SmartScreen,
  Gatekeeper `xattr -cr`), known limitations.
- **Branding:** a real app icon (`src-tauri/app-icon.svg`, regenerated icon
  set, favicon) replacing the Vite/Tauri placeholders; branded NSIS
  header/sidebar (`src-tauri/installer/`), per-user install.
- **Docs:** README (install table, per-OS build instructions, architecture,
  testing, releases, signing secrets, contributing, filing issues);
  AGENTS.md (13 hard rules, bundle layout, CI observability, gotchas);
  PLAN.md (three platforms, licensing, decision log); this file.
- **Version:** 0.0.2 in `package.json`, `package-lock.json`,
  `src-tauri/tauri.conf.json`, `src-tauri/Cargo.toml`, `src-tauri/Cargo.lock`.
- **Gates:** cargo 77/77 · clippy clean · vitest 34/34 · build ok.
- **CI:** green on the PR head `b8aa5f8` — push run
  [48842775341](https://github.com/auxfix/yt-dlp-ui/actions/runs/48842775341)
  and pull-request run
  [48842786536](https://github.com/auxfix/yt-dlp-ui/actions/runs/48842786536):
  Frontend, Rust, Linux (`yt-ui_0.0.2_amd64.AppImage` 294 MB,
  `yt-ui_0.0.2_amd64.deb` 235 MB, engine run from the extracted AppImage and
  the installed `.deb`), Windows (`yt-ui_0.0.2_x64-setup.exe` 156 MB,
  installed per user, engine run from `<install>\engine`), macOS
  (`yt-ui_0.0.2_universal.dmg` 253 MB, universal, macOS 12.0+, codesign
  strict: passed); each pipeline's `ffmpeg license: GPL-3.0-or-later`.
  Fast-forward merged.

### Release v0.0.2 — tagged; the `Release` job failed; superseded by v0.1.0

- **`main` green at `b8aa5f8`:** [run 48846587387](https://github.com/auxfix/yt-dlp-ui/actions/runs/48846587387) — Frontend,
  Rust, Linux and Windows in ~7 minutes; the macOS job was cancelled twice by
  runner capacity (18:37 and 18:53 UTC, never got a runner) and went green on
  attempt 3 (runner acquired 19:00:26 UTC, green 19:16:27 UTC). The status
  page showed no incident.
- **Tag:** `v0.0.2` (annotated) pushed 19:16:46 UTC → run
  [48856471538](https://github.com/auxfix/yt-dlp-ui/actions/runs/48856471538): all five jobs green, then **`Release` failed**:
  `RELEASE FAIL — expected exactly one *.AppImage in dist/, found 0`. Nothing
  was published.
- **Root cause, read from the upload log:** the Linux job uploads two paths
  (`bundle/appimage/*.AppImage`, `bundle/deb/*.deb`); `actions/upload-artifact`
  makes their least common ancestor (`…/release/bundle`) the artifact root, so
  `dist-linux` holds `appimage/…` and `deb/…`. `download-artifact` with
  `merge-multiple: true` keeps that layout, and `ci-release.sh` counts
  artifacts at depth 1 of `dist/`. The Windows and macOS artifacts have one
  path each and are flat — which is why the stubbed dry run (flat dummy files)
  could not see it.
- **Fix, not on `main` yet:** stage the Linux bundles into one flat directory
  before the upload, make `ci-release.sh` nest-tolerant, and test the script in
  CI against fixture artifacts including a nested one. It lands with the
  v0.1.0 release work (`ASSIGNMENT-v0.1.0.md`, PR 11 / C-5); until then every
  tag run fails the same way. **→ fixed in the v0.1.0 CI-hygiene PR (PR 1),
  ahead of plan — see the v0.1.0 work log.**
- **Superseded:** the owner's `ASSIGNMENT-v0.1.0.md` (written 18:45 UTC, merged
  19:10 UTC as #8) makes **v0.1.0** the next release and drops 0.0.2. The tag
  stays as it is (that assignment forbids deleting a tag); the v0.1.0 notes
  must compare against v0.0.1, not against this childless tag.

### Deviations from the assignment (stated, not hidden)

- **Pull requests: opened by hand, described by the agent.** The dev machine
  had no `gh`/token when the branches were pushed (see §11.7) and the Actions
  token is not allowed to open pull requests, so the repository owner opened
  all seven pull requests by hand (2026-12-11, 17:44–17:45 UTC) from every
  branch that was on the remote: #4 = `pr/2-windows-pipeline`, #3 =
  `pr/3-macos-pipeline`, #7 = `pr/4-licensing-docs-release` — plus #1, #2,
  #5, #6 from the throwaway `ci/macos-retry-*` branches, which never had
  anything to merge. Once `gh` was logged in, the agent wrote the titles and
  the descriptions of #3, #4 and #7 (the branch's commit message plus the CI
  evidence), closed the four throwaway ones with a comment, and retitled #1
  and #2. Each real PR was merged by pushing a fast-forward of `main` over
  SSH; GitHub marks a PR as merged once its head commit is on `main`. From
  now on the agent opens PRs itself (`AGENTS.md`, "Pull requests").
- **A personal access token was pasted into the chat** while the missing
  credential was being discussed. It was used for one test call and is not
  what the agent works with (that is the keyring login of `gh`); no copy was
  kept on disk or in the repository. It was broader than this repository
  needs — it should be revoked on GitHub.
- **`ubuntu-22.04`, not `ubuntu-latest`, for the Linux jobs** — deliberate,
  pre-existing: the oldest supported image keeps the widest glibc reach for
  the AppImage/`.deb`. (`windows-latest` and `macos-latest` as specified.)
- **npm, not pnpm** — the repo has `package-lock.json` and no pnpm lockfile.
- **`unset ARGV0`** is a quirk of the dev machine's ZCode shell only; CI is
  unaffected.
- **macOS 12+**, not 11+ — see PR 3.
- **Unsigned** by decision; the signing hooks are wired but untested (no
  certificates).
- **v0.0.2 is tagged but not released** — its `Release` job failed on a real
  bug (work log above) and the owner's next assignment
  ([`ASSIGNMENT-v0.1.0.md`](ASSIGNMENT-v0.1.0.md)) replaces 0.0.2 with 0.1.0.
  Section 3.2 of the v0.0.2 assignment ("release published") is therefore not
  met for 0.0.2.
- **Signing hooks check the secret in the shell, not with a step `if:`** —
  `secrets` is not available in `if:` conditions. The Windows step returns
  early in pwsh when `WINDOWS_CERTIFICATE` is empty; the macOS step exports
  only the `APPLE_*` variables that are set.

---

## Work log — v0.1.0

One entry per pull request of [`ASSIGNMENT-v0.1.0.md`](ASSIGNMENT-v0.1.0.md):
branch, what, why, evidence, CI link. Rule IDs are the assignment's.

**Order of the remaining PRs (delivery plan §9).** The queue engine (the
plan's PR 7, `feat/queue`) is being built BEFORE the download-tab UI (the
plan's PR 6): the UI's primary button is "Add to queue", so it needs the
queue's commands and events to exist first. PR 6 will be numbered PR 6 in
`docs/context/` even though it lands after this iteration.

### PR 1 — CI hygiene (C-1, C-2, C-3)

Branch `ci/hygiene`, stacked on the context-folder commit (pull request #9).

- **C-2, one run per push.** The `pull_request` trigger is gone. It ran the
  whole workflow a second time for the same commit — three Linux-class
  runners and one scarce macOS runner per open pull request; every amended
  commit left two full runs behind. A pull request now shows the checks of
  its head's push run.
- **C-1, concurrency.** Group `ci-<event>-<ref>`; `cancel-in-progress` is
  true only for pushes to branches other than `main`, so a superseded push
  frees its runners and neither a tag run nor `main` is ever cancelled.
- **C-3, the macOS capacity policy.** A cancelled macOS job is never "fixed"
  in code. `macos-requeue.yml` (a `workflow_run` workflow on `CI`) runs
  `scripts/macos-requeue.sh` after every CI run. It re-runs the failed jobs
  in place only when all of this holds: the macOS job is the sole non-green
  job and its conclusion is `cancelled`; the run is for the branch tip or a
  tag (never a superseded commit); fewer than three attempts were made;
  nobody is re-running it yet. Verified against a stub `gh` in nine
  scenarios (tip, superseded, tag, last attempt, a real macOS failure,
  another job failed, all green, already re-running, no branch given). The
  real capacity case can only be observed once the workflow is on `main`.
- **Backlog issues.** The fifteen items of §11, the macOS FFmpeg Intel
  source and the "PLAN v2" proposal are issues #10–#26.
- **The broken `Release` job, fixed here — ahead of plan.** The first real
  tag run (48856471538) failed because `dist-linux` was nested. Three
  changes: the Linux job stages both bundles in one flat directory and
  uploads that; `ci-release.sh` flattens whatever it is given; and a new
  **Release rehearsal** job runs on every branch push — it downloads the
  real artifacts exactly like `Release` and runs the script with
  `RELEASE_DRY_RUN=1` (verify, `SHA256SUMS`, notes; publishes nothing), so a
  broken release path shows up on a pull request, not at the tag.
  RED → GREEN against the real layouts (`test-rehearsal.sh`, eight checks
  since PR 2 sourced the release title from `brand/brand.json`): the script
  as it was on `main`
  fails on the nested layout ("expected exactly one *.AppImage in dist/,
  found 0"); the new one passes on the nested and on the flat layout, still
  fails on a missing DMG, calls nothing but `gh run list` in a rehearsal,
  and without the flag refuses to publish from a branch ("missing
  hand-written release notes").
- **CI:** the run on this head is linked in the pull request's description
  and added here with the next PR's commit (a commit cannot contain the id
  of the run it triggers).

### PR 2 — brand (B-1…B-16, PLAN v2)

Branch `chore/brand`, stacked on `ci/hygiene`.

- **Named.** `Winch` / `winch` / `com.auxfix.winch`, chosen per §5.2 with the
  evidence recorded in [`docs/brand.md`](docs/brand.md) (1 563 same-shape
  GitHub repos, none a media downloader; no downloader/app collision on the
  web). `brand/brand.json` is the single source of truth; the naming,
  migration and four-roots decisions made on the owner's behalf are listed
  there under "Decisions made on the owner's behalf".
- **Rebranded everywhere the old brand lived (§5.5):** manifests (package
  `winch`, lib `winch_lib`, `mainBinaryName "winch"`), `index.html` (title +
  `winch-theme` pre-paint key), the shell (brand name/tagline/footer now come
  from the new `src/strings.ts`, the start of S-5), README,
  THIRD-PARTY-LICENSES, AGENTS, PLAN, the release script
  (`--title` = `$(brand.json name) $tag`), the fetch-engine comment, test
  fixture names, `.gitignore`. Unpublished v0.0.2 release notes and
  screenshots **deleted** (C-8; v0.0.2 never shipped).
- **Logo (B-8/B-9):** `brand/logo.svg` — gradient tile, white lowercase "w"
  as one continuous four-diagonal zigzag stroke; `src-tauri/app-icon.svg` is
  a byte-identical copy (gate-checked); full icon set regenerated
  (`tauri icon`, android/ios/64x64 removed), favicon and the NSIS
  header/sidebar artwork redrawn and rebuilt to BMP.
- **Palette/type scale (B-10):** `brand/brand.css` (brand colors + system
  font stack + type tokens), imported as the first line of `src/App.css`;
  `App.css` maps its theme variables onto the tokens, so nothing shifts
  visually.
- **The gate (B-12/B-14):** `scripts/check-brand.sh` runs in the `frontend`
  job. It fails when package/Cargo/tauri/HTML/shell/release-title/README
  disagree with `brand.json`, when the app icon is not a byte-identical copy
  of the master logo, or when old-brand strings appear outside the allowlist
  (historical: CONTEXT.md, docs/context/, the assignment, the published
  v0.0.1 notes; sanctioned: exactly one line each in `migrate.rs` and
  `strings.ts`). RED → GREEN: with the window title deliberately broken it
  prints `check-brand: FAIL — tauri.conf.json window title is 'Old Window
  Title', brand.json name is 'Winch'`; on the real tree
  `check-brand: OK — everything agrees with brand/brand.json (name: Winch,
  slug: winch)`. The gate greps tracked files, so it needs `git add` first
  when run locally.
- **Data migration (B-16):** `src-tauri/src/migrate.rs` runs once in
  `setup`, before any store reads: copies settings, history and the app-data
  engine download from the legacy 0.0.x directories (the new dirs' siblings
  named with the legacy identifier), never overwrites, leaves the legacy
  side untouched, writes a marker (`imported-from-0.0.x`), does nothing when
  the new dirs already have data or the legacy side is absent. The report
  `{imported, downloads}` reaches the UI via the `migration_status` command
  and shows as the one-time dismissible banner (exact string on the
  sanctioned `strings.ts` line). Ten table-driven temp-dir tests: copies of
  all three files, history-only, settings-only, N counted (3 and 7), second
  run blocked by the marker, pre-existing marker, each of the three new-dir
  files blocking, legacy absent, legacy without the expected files.
  Decision recorded in `docs/brand.md`: migrated history entries get
  `platform = youtube` when the field arrives with the history schema; this
  PR copies history unchanged.
- **PLAN v2 (§10):** `PLAN.md` now carries the v0.1.0 scope table (ten
  superseded locks) with the unchanged list, plus a Decision log entry dated
  2026-12-11 citing issue #26.
- **`ci-smoke.sh` no longer guesses bundler paths:** it reads productName/
  slug from `brand.json` with node and discovers layouts — the AppImage
  engine dir is found under `usr/lib` in the extracted image, the `.deb`
  package name comes from `dpkg-deb -f` and its files from `dpkg -L`,
  Windows expects `%LOCALAPPDATA%/<productName>/<slug>.exe`, macOS
  `<productName>.app/Contents/MacOS/<slug>`. Only a real runner can confirm
  each bundler's exact output names (tracked in `docs/context/07`).
- **Tests:** cargo 77 → **87** (10 migration tests, RED→GREEN by habit),
  vitest 34 → **36** (banner shown with the exact string + dismissed; no
  banner when nothing was imported). All four gates plus the brand gate
  green locally.
- **CI:** green on the head `91f37a2` —
  [run 48872974559](https://github.com/auxfix/yt-dlp-ui/actions/runs/48872974559).

### PR 3 — platforms (P-1…P-7, S-1…S-5)

Branch `feat/platforms`, stacked on `chore/brand` (`91f37a2`). CI: the run on
this head is linked in the pull request.

- **Platform profiles (`src-tauri/src/platform.rs`, new).** One row per
  platform in `PROFILES` (id, display name, badge, hosts, cookie domains,
  `login_expected`, `impersonate`, known-limitations text, guide anchor) —
  adding a platform is a row plus its tests. `Platform` = youtube,
  instagram, vk, rutube, other; an unknown site is never blocked (P-1).
- **Pure link pipeline (P-3…P-5):** `normalize` trims, takes the first
  http(s) link out of surrounding words, adds `https://` when the scheme is
  missing, and errors with "not a link" (surfaced as "That doesn't look
  like a link") when the host has no dot — no network call anywhere.
  `classify` matches hosts case-insensitively, with or without `www.`/`m.`,
  suffix-anchored (`youtube.com.evil.example` and `notvk.com` stay Other).
  The classifier decides only the platform; single vs playlist comes from
  metadata in a later PR.
- **Engine shapes confirmed** with the bundled yt-dlp via
  `--list-extractors` (read-only): `youtube`/`YoutubeYtBe`/`youtube:playlist`/
  `youtube:tab`/`YoutubeLivestreamEmbed`/`youtube:user`/`youtube:music:search_url`,
  `Instagram`/`instagram:story`/`instagram:tag`/`instagram:user` (CURRENTLY
  BROKEN upstream — in the limitations text), `vk`/`vk:wallpost`/`vk:uservideos`,
  `rutube`/`rutube:channel`/`rutube:playlist`/`rutube:embed`. Not visible in
  extractor names and kept from the assignment's P-3 table without
  confirmation: youtube-nocookie.com, YouTube /shorts/, vk.ru, vkvideo.ru,
  VK clips and /video?z=, Rutube /shorts/ — named in the module docs.
  Classification is host-only, so unconfirmed paths don't affect it.
- **P-6:** `unsupported_message(Platform)` maps "engine could not handle
  platform X" to "not supported for {Platform} yet" (None for Other); PR 4's
  error classifier will call it — unit-tested now, `#[allow(dead_code)]`
  until then.
- **P-7:** `--impersonate chrome` stays hardcoded in the argv builder
  (behavior unchanged) and `impersonate: true` sits on every profile row as
  the per-profile field a later PR wires through.
- **Settings schema v2 (S-1…S-5).** `settings.rs` rewritten: `schemaVersion`
  in the file; every load passes through the one `migrate` function (the
  version-less 0.0.x format migrates forward with its four legacy keys;
  unknown keys are preserved via a `#[serde(flatten)]` catch-all and
  rewritten on save; an invalid value is dropped to its default and yields
  exactly one non-blocking notice). The full v2 key set is defined NOW from
  the S-3 table (downloads, output preset/resolution, queue, post-processing,
  proxy, theme, engine, cookies unchanged) with all defaults in
  `Settings::default()` asserted row by row by `s3_defaults_table` (S-4).
  Values render in later PRs.
- **Theme moved into settings** (`system | light | dark`, replacing the
  localStorage-only toggle): settings are the only theme source and a file
  without one gets the `system` default. The pre-paint script in
  `index.html` resolves system via `prefers-color-scheme` and reads only
  `winch-theme` — the new app's own display cache (written by the shell on
  every change), not a settings source. Decision recorded here: an existing
  user's theme choice **cannot be carried over** — it lived in the old
  app's webview storage (keyed under the old identifier), which the new
  identifier never reads, and `winch-theme` never shipped in a release. The
  toggle cycles the three values and persists via `set_settings`.
- **Settings UI:** the seven S-3 sections (Downloads, Output, Authorization,
  Network, Interface, Engine, Advanced), each with "Reset to defaults"
  behind a confirmation; changes apply immediately — the Save button is
  gone. Only what works today renders (folder, cookie source + file, engine
  override + Update engine, theme); Output/Network/Advanced carry a
  placeholder hint until their PRs. All new prose lives in `src/strings.ts`.
- **Download tab, minimal:** a platform badge and the not-a-link hint via
  the new `#[tauri::command(async)] classify_link` (pure, offline); a
  platform chip style and the settings section head landed as a few lines in
  `App.css` (PR 10 owns the redesign).
- **What went wrong:** the first `host_of` stripped userinfo at the first
  `@` anywhere, so `youtube.com/@handle` was "not a link" — userinfo is now
  stripped inside the authority only; the v2 sanitizer flagged *absent*
  number keys as invalid (`None && is_some()` evaluates false), producing a
  spurious notice on every valid file — absent is now explicitly ok; and
  the legacy theme-key fold first needed `yt-ui-theme` literals in three
  tracked files, which tripped the B-14 brand gate — the fold was then
  dropped entirely (see the theme decision above; string-splitting to dodge
  the gate is not acceptable) and the literals removed.
- **Tests:** cargo 87 → **110** (13 platform tests incl. every P-3 shape and
  look-alike negatives; settings 7 → 17: legacy migration, unknown-key
  roundtrip, invalid-value notices, schema+theme-only file fully defaulted
  without a notice, S-4 table), vitest 36 → **47** (theme cycle + persist,
  settings-wins-over-localStorage, a no-theme file stays on system and
  persists nothing, notice shown once, badge, hint, S-3 sections, immediate
  apply, reset with confirmation). All four gates plus check-brand green
  locally.
- **CI:** green on the head `3292694` —
  [run 48878224210](https://github.com/auxfix/winch/actions/runs/48878224210).

### PR 4 — authorization, proxy, errors (A-1…A-11, X-1…X-6, E-1…E-5)

Branch `feat/auth-network`, stacked on `feat/platforms` (`3292694`). Not
pushed from this iteration (single-commit delivery, no `gh` writes), so
there is no run on this head yet; all gates green locally and recorded
below. See `docs/context/09_auth_network_errors.context.md` for the full
account — what follows is the summary.

- **Per-platform authorization (`src-tauri/src/auth.rs`, new).** Settings
  v2 gained `auth`: one cookie source per first-class platform plus the
  Other-sites profile, each `default | browser | file | none` with a path
  for `file`. A-2 is the pure `resolve` chain (platform row → Other
  profile → none; `default` on Other itself means none); the defaults
  table keeps 0.0.x behavior (first-class rows `default`, Other `browser`
  = Chrome everywhere). A-3: the 0.0.x global source migrates into BOTH
  YouTube's row and the Other default, Instagram/VK/Rutube start as
  `default`. A-5 validates a cookies.txt at pick time (`set_settings`
  refuses invalid files with a reason key) and again when a job starts;
  Netscape check = first non-comment line with ≥ 7 tab-separated fields.
  A-6 non-blocking warnings (no cookie for the platform's domains; file
  older than 30 days). A-7 only the path is stored, and a test scans
  serialized settings + history for a `Cookie: name=value` pattern. A-9
  chips come from the `auth_status` command (file reads only, no network
  probing). A-10 "How do I get cookies.txt?" opens
  `<brand website>cookies-guide#<anchor>` through `tauri-plugin-opener`
  (capability scope: `https://auxfix.github.io/*` only; Rust-side
  `open_guide` command — the JS package is not in this checkout, so no
  npm dependency was added). A-11 `login_warning` is the pure hook PR 6/7
  call, unit-tested now.
- **Proxy (`src-tauri/src/proxy.rs`, new).** One global address plus
  `proxy_overrides` per platform (X-1); validation of
  `http(s)/socks5(h)://[user:pass@]host:port`, port 1–65535, IPv6 in
  brackets (X-2) — enforced in `set_settings`. Downloads get `--proxy`
  (override wins, X-1/X-3), the engine updater builds its reqwest client
  through the global proxy when set (reqwest gained the `socks` feature,
  `default-features = false` + `default-tls` kept per AGENTS.md rule 7),
  and `test_proxy` does the bounded 10 s generate_204 check reporting
  milliseconds (X-4). X-5: `proxy::mask` renders credentials as
  `user:•••@host:port` everywhere the app displays the address (the
  download-start log line, the settings hint); the raw value lives only
  in the settings file and the `--proxy` argv — deviating from the letter
  of "stores" because a masked stored value could not function; recorded
  as the accepted reading.
- **One error classifier (`src-tauri/src/errors.rs`, new).** Pure
  `classify(output, platform, phase)` → class + plain sentence + at most
  one action + auto-retry flag, buckets ordered most-specific first.
  P-6: unsupported on a first-class platform reads "not supported for
  {Platform} yet" with the Update-engine action. E-5: HTTP 403 →
  `auth_required` exactly for `login_expected` platforms (Instagram, VK),
  `unknown` elsewhere — explicit and tested. E-2: `StoppedByApp` exists
  so the type can represent a job the app stopped (PR 7's queue maps it
  BEFORE calling `classify`; the classifier itself never returns it).
  E-3: `offers_update_engine` + the nightly-stamp age parse feed the
  `offerUpdateEngine` flag on `Finished`. E-4: history entries gained
  `errorClass`/`errorMessage`/`engineOutput` (last 2000 chars). The old
  YouTube-specific `classify_is_cookie_issue` is gone — the A-4 retry
  predicate is now "cookies were used and the class is auth_required",
  retried once without cookies.
- **Real-engine verification (P-8) → `docs/platforms.md` (new).** All
  probes read-only `--simulate` with engine `2026.12.10.232943`
  (2026-12-12). Verified: YouTube anonymous/audio-only/best-quality via
  the local socks5h proxy, YouTube channel tab (playlist semantics), a
  real Rutube video scraped from the front page, Instagram's real
  anonymous login wall, VK deleted-video and access-restricted texts, and
  a dead-socks proxy failure that pinned the `proxy_error` markers.
  Could not verify from this network: a YouTube age-gated link, cookie'd
  Instagram/VK runs (no account), a VK anonymous video (catalogs need
  login here) — named as such in the doc.
- **UI.** Settings → Authorization renders the five rows with per-platform
  source selects, file pickers, chips, warnings and the how-to button;
  Settings → Network renders the global proxy, five overrides, the masked
  hint and "Test connection"; the Download tab's failure card shows the
  classifier sentence, at most one primary action, the E-3 Update-engine
  offer and the raw output collapsed under "Technical details". All new
  prose lives in `src/strings.ts` (the error sentences are the one
  deliberate exception — they are business data produced by the
  classifier and stored in history verbatim).
- **Tests:** cargo 110 → **153** (classifier table/specificity/phase/E-3/
  E-5/A-7/E-4 tests incl. the real captured failures; auth resolution,
  migration, validation, warnings, chips; proxy validation/mask/effective;
  settings auth+override roundtrips and sanitize; history defaults). vitest
  47 → **55** (chips, warnings, how-to, network section, masked proxy,
  E-1/E-3 error card, banner now keyed on `errorClass`). vitest, `npm run
  build`, cargo test, clippy `-D warnings` and check-brand green locally.
- **CI:** green on the head `9d9b0ca` —
  [run 48932729111](https://github.com/auxfix/winch/actions/runs/48932729111).

### PR 5 — formats, files, metadata, CSP (M-2, F-1…F-9, N-1…N-7, U-7, V-2)

Branch `feat/formats`, stacked on `feat/auth-network` (`9d9b0ca`), two
commits: the Rust/core half first (`da52d66`), the UI half on top. See
`docs/context/10_formats_files.context.md` for the full account; the
core bullets below are unchanged from the first commit, the UI bullets
follow them.

- **Metadata command (M-2, `metadata.rs` new).** `fetch_metadata(url,
  requestId)` (`#[tauri::command(async)]`) runs the engine with
  `--dump-single-json --flat-playlist --playlist-items 1-100
  --skip-download` — nothing downloads, nothing is written — plus the
  platform's resolved cookies/proxy and P-7 impersonate; 25 s hard
  timeout, `cancel_metadata(requestId)` flips a per-request flag the
  wait loop polls. Returns camelCase `{platform, title, channel,
  durationSecs, thumbnail, kind: video|audio|playlist|live, isLive,
  heights (desc, deduped), playlist {total, entries[≤100]},
  estimatedBytes, uploadDate, videoId}`; errors carry
  `{class, sentence, message}` from the one classifier. M-6: a live
  result is recognisable (`kind: "live"`, `isLive: true`) and
  `start_download` also refuses live links outright.
- **Output presets (F-1…F-9, P-7; `presets.rs` new).** Six presets as
  data (`audio-mp3`, `audio-m4a`, `audio-original`, `video-mp4`,
  `video-best`, `custom`); `build_format_args(preset, options)` is the
  pure argv function. F-1: the cap is `-S res:N` plus `[height<=N]`
  filters with an uncapped last-resort branch (lower wins; "Best
  available" omits both; resolution 0 = best). F-2: re-encoding exists
  only on the audio extraction path (`-x`); video presets select and
  merge with stream copy. F-4: every video selector carries `/b`
  single-file branches. F-5: `--audio-quality` only on converting
  audio presets (Auto omits it). F-6: `unsupported_toggles` +
  `toggle_support` command return toggle + one-line reason; the builder
  never passes a flag for an unsupported toggle. F-7: `--print
  after_move:filepath` (unchanged) is the recorded path. F-8: history
  gained `preset` (label) + `selector` (exact `-f`/extract argv). F-9:
  `classify_phase` splits engine lines into download/merge/convert and
  the field rides on Progress and Log (additive — the event shape is
  otherwise unchanged). P-7: `EngineConfig.impersonate` now wires the
  profile row through `build_args` (omits the flag when a profile ever
  turns it off).
- **F-3, the MKV rescue.** A failed run whose tail matches real
  container-refusal markers ("unable to merge", "could not find tag
  for codec", …) is retried ONCE with `--merge-output-format mkv`
  swapped in; success emits the note "Saved as MKV — the requested MP4
  container could not hold these streams." as a Log line and carries it
  on `Finished.note` (additive field). Plain download errors never
  trigger the retry.
- **File names, folders, space (N-1…N-7; `filenames.rs` new).** The
  token engine validates `{title} {channel} {platform} {quality} {year}
  {date} {index} {id}` (unknown token → error listing the valid ones);
  the sanitizer replaces forbidden/control characters, suffixes
  reserved device names (CON…LPT9, case-insensitive, also with an
  extension), strips trailing dot/space, caps the stem at 200 chars on
  a character boundary and keeps Unicode/emoji; `free_target` yields
  `name (2)`, `name (3)`… without overwrite or skip; `partial_siblings`
  lists `.part`/fragment/`.ytdl`/`.temp` leftovers (consumed by Q-6 in
  a later PR); `ensure_folder_writable` probes create+delete;
  `space_requirement` is 1.5× with conversion, 1.1× without;
  `free_bytes` via `statvfs` (unix) / `GetDiskFreeSpaceExW` (windows) —
  `libc` and `windows-sys` became direct deps (both were already
  transitive, both MIT OR Apache-2.0; THIRD-PARTY-LICENSES updated).
  N-2: platform subfolders (`/YouTube/…/Other/`) default on.
- **Download start rewired (today's single-download behaviour kept:**
  same events, throttles, history write, kill-on-exit). New signature
  `start_download(url, mode, options?, force?)` → typed outcome
  `{type: "started"| "folderNotWritable" | "needSpace", …}`: folder
  probe first (N-6), then the metadata pass (failure = fallbacks, M-7),
  live refusal (M-6), the space check returning `needSpace` with
  `requiredBytes/freeBytes/message` unless `force` (N-7), then
  template render → sanitize → collision-free target →
  `-P <folder> -o <Platform>/<name>.%(ext)s` with the preset's argv.
  Legacy `{url, mode}` calls reproduce the old argv exactly (mode
  audio → MP3 preset, mode video → remembered video preset).
- **What went wrong:** the first "best available" selector concatenated
  empty height filters into `bv*+ba/b/bv*+ba/b` (test caught it);
  `resolution: 0` fell through to the remembered 1080 cap instead of
  meaning best available; the first argv tests inherited
  `embedMetadata: true` from the defaults table and the exact-argv
  assertions had stale indices after toggles joined the block — all
  fixed against the tests (RED → GREEN by habit).
- **Tests:** cargo 153 → **203** (presets 12 incl. the five required
  exact-argv examples; filenames 15; metadata 13 incl. cookie/proxy
  argv and the age-restricted fixture; start-helper tests 7). vitest
  unchanged this half; `npm run build`, cargo test, clippy `-D
  warnings` and check-brand green locally. CI on this head:
  run [48937319084](https://github.com/auxfix/winch/actions/runs/48937319084)
  (id read back with `gh run list --branch feat/formats` after the push,
  filled in by the PR 7 commit as planned).
- **UI half (second commit).** Settings → Downloads: filename template
  with the three one-click choices and a live example rendered in TS
  token-for-token like `filenames::render`, unknown tokens refused
  inline with the valid list (N-1), platform subfolders default on
  (N-2). Settings → Output: the six presets, the resolution list (360p
  … 4320p, Best available; switching preset applies its default —
  Universal 1080p, Best 2160p), the audio-quality selector only for
  the presets that convert (F-5), the three post-processing toggles
  disabled with their `toggle_support` reasons (F-6), and the Custom
  controls (container, video/audio codec, fps cap, SDR-only); "Reset
  to defaults" covers all of it; new settings keys `audio_bitrate`,
  `custom_*` ride the serde-defaulted schema v2 (no migration needed).
  Download tab: the start call shape is unchanged (`{url, mode}` — the
  backend resolves the remembered output options), the typed outcomes
  render as `folderNotWritable` → message + "Choose a download folder"
  (picker, then an automatic retry with the saved folder) and
  `needSpace` → "Needs about … GB" + Continue anyway (`force: true` /
  Cancel), `convert` shows its own "Converting"/"Merging" chip (F-9),
  `Finished.note` shows once on the done card (F-3), and the live
  refusal surfaces the backend sentence with no action (M-6, E-1).
- **F-3 consistency (small core change).** "Video · Best quality"
  merged into MKV before; per F-3 the video presets' default merge
  target is MP4, so `merge_format`/`nominal_ext` now say `mp4` and the
  already-implemented one-time MKV rescue covers incompatible streams.
- **New gates (C-4).** `src-tauri/src/async_gate.rs` (U-7): a test that
  parses the compiled `generate_handler!` list out of `lib.rs`
  (`include_str!`, the registration is the source of truth) and fails
  for any **sync** command outside a two-entry pure allowlist
  (`migration_status`, `cancel_metadata`) — get/set_settings,
  set_cookie_file and get_history became `#[tauri::command(async)]`
  because they do file I/O. `tauri.conf.json` carries the real CSP
  (V-2): `default-src 'self'; script-src 'self' '<sha256 of the
  index.html pre-paint theme script>'; style-src 'self'
  'unsafe-inline'; img-src 'self' data:; connect-src 'self' ipc:
  http://ipc.localhost`. Remote thumbnails have exactly one door:
  `fetch_thumbnail` (`thumbnail.rs` new) — https + host allowlist
  (ytimg.com, yt3.ggpht.com, yt3.googleusercontent.com,
  cdninstagram.com, fbcdn.net, userapi.com, rutubelist.ru) + 3 MB cap
  → `data:` URL; preview (PR 6) and history (PR 9) must use it.
- **Screenshots (U-9).** AppImage built locally, real app driven on
  Xvfb; six shots for this PR (download/settings/settings-2 ×
  dark/light, downscaled to 800×600) stored under
  `docs/context/shots/10-*.png` and embedded in
  `docs/context/10_formats_files.context.md`; PR 4's four settings
  shots stored as `docs/context/shots/09-*.png` and embedded in
  `docs/context/09_auth_network_errors.context.md`. CSP verified
  non-blank by the same run.
- **Tests (both halves):** cargo 153 → **208** (+ thumbnail host/URL/
  base64 4, async gate 1; argv tests updated to the F-3 MP4 merge);
  vitest 54 → **70** (Downloads/Output sections 7, download outcomes
  6, one PR 4 settings test reused); `npm run build`, cargo test,
  clippy `-D warnings`, check-brand green locally. No CI run exists on
  this head (pushes and `gh` writes are out of scope for this
  iteration).

### PR 6 — download tab: preview, playlist checklist, layout, strings lint (M-1, M-3…M-9, U-2, S-5)

Branch `feat/download-ui`, one commit on `main` @ `9dc323c`. Built after
the queue PRs by decision — the primary action was already "Add to
queue" — and it fills the three hooks the queue-UI PR left
(`onLinkPasted`, `onCancelPreview`, `renderThumbnail`'s slot). Full
account: `docs/context/15_download_ui.context.md`.

- **Layout (U-2):** link field + Paste + Fetch in one row; the preview
  row (card left, format controls right); "Add to queue"; the queue
  list (the live engine log stays the collapsible log inside the active
  row); a three-step empty state.
- **Preview (M-1, M-7):** `src/components/preview/usePreview.ts` —
  500 ms debounce for typed links, immediate fetch on paste/Fetch,
  exactly one request in flight: a newer link calls `cancel_metadata`
  on the older requestId and a late stale answer is dropped by
  requestId; Enter adds without waiting; Esc cancels.
- **Card (M-3, M-8):** thumbnail through `fetch_thumbnail` only (V-2),
  title/channel/duration/platform/kind, the heights that really exist;
  a remembered cap above the video's maximum selects the real maximum
  labelled "720p — best available"; the chosen height rides as
  `options.resolution`.
- **States (M-4, E-1):** idle / static skeleton / ready / error — the
  error card shows the classifier's sentence with one primary action
  and the raw line under Technical details.
- **Playlists (M-5, M-6):** entry checklist (first 100 loaded, select
  all/none, "N of M selected"), a >200 warning, adding through
  `add_playlist` with exactly the selected ids; live streams refused
  before download ("Live streams aren't supported yet"), finished
  recordings download normally.
- **A-11** proactive login warning from `auth_status` before adding.
  **M-9** the last 50 previews cached in a module-level Map — session
  memory only, never disk.
- **S-5 lint is a gate:** `tests/strings-lint.test.tsx` parses
  `src/App.tsx` + `src/components/**` with the TypeScript compiler API
  and fails on JSX text nodes and visible attributes (`aria-label`,
  `title`, `placeholder`, `alt`) containing words; allowlist: the file
  name `scripts/fetch-engine.sh` and `ETA`. Proven RED on a hard-coded
  sentinel sentence, GREEN on the real tree. It flushed 16 pieces of
  existing prose into `src/strings.ts`: the preflight banner
  ("Missing components", hint around the `scripts/fetch-engine.sh`
  code element, "Recheck"), both "Dismiss" buttons, the "Sections"
  aria-label, "Loading…" / "No downloads yet", "ETA", the engine-row
  prose and the Browse/Clear engine aria-labels, "Engine:",
  "Engine update failed:", "Save failed:", the blocked-preflight
  sentence.
- **Tests:** vitest 88 → **107** (download-ui.test.tsx: debounce,
  paste, Enter-without-waiting, single-flight + stale drop, Esc, the
  four states, checklist count/all/none, add_playlist selection, the
  >200 warning, live refusal, finished recording, the real-maximum
  picker, the 50-link cache, the login warning, empty state; plus the
  lint). `npm run build`, check-brand green. No Rust change. Screenshots:
  `docs/context/shots/15-download-{dark,light}.png` (a live Rutube
  ready-card shot was attempted and abandoned — under Xvfb the XTEST
  driver corrupts the typed link, see the context file's left-open).
- **CI:** green on the head `7b40756` —
  [run 48968388517](https://github.com/auxfix/winch/actions/runs/48968388517).

### PR 7 — queue engine (Q-1…Q-13)

Branch `feat/queue`, stacked on `feat/formats` (`d3acf5d`), one commit.
The queue engine is built BEFORE the download-tab UI (the plan's PR 6)
because that UI's primary button is "Add to queue" — see the ordering
note at the top of this work log.

- **Model + state machine.** `queue/mod.rs` owns the eight §6.5 states
  with a tested transition table (`legal_transition`); commands on a job
  in the wrong state are `Err`, never silent mutations. A job stopped by
  the app is never an error (E-2): pause/cancel/quit speak through
  `RunControl` stop reasons, and a run superseded by a pause-races-resume
  is fenced off by a generation number so only the current run finalizes
  state. `queue/runner.rs` holds the seams: `Runner` (real yt-dlp vs a
  scripted fake) and `Clock` (wall time vs a virtual clock) — which is
  why the 15 s/60 s backoff and the 180 s stall are tested in
  milliseconds.
- **Scheduler (Q-3).** FIFO; `parallel_downloads` clamped 1–5;
  `parallel_per_platform` active jobs per platform; a held-back job
  carries `hold_reason = "waiting_for_platform"` (the UI composes the
  "waiting for another {Platform} download" prose, S-5). `tick()` runs on
  a 250 ms timer thread off the UI thread and whenever a slot frees.
- **Lifecycle (Q-4…Q-9).** Pause keeps partials; resume reuses them and
  clears the percentage until the engine reports one (Q-5); cancel kills
  and deletes partials unless `keep_partial`, removes the job and never
  writes history (Q-6/H-1); retry re-queues in place reusing partials,
  restart deletes them first (Q-7). Automatic retries for
  `network`/`rate_limited`/`stall`, at most the setting, 15 s then 60 s —
  in THIS PR for the three transient classes only ("only" was the PR
  brief's deviation from §6.8's table; PR 8 gave `postprocess_failed`
  its exactly-one retry) — countdown exposed as `retryInSecs` + `retryAttempt`/`retryTotal`
  (Q-8); the stall watchdog turns a no-output window into a transient
  failure (Q-9), the engine's own retries untouched. The per-job checks
  of PR 5 run inside each job: folder (N-6 — the failure HOLDS the whole
  queue and lifts itself when the folder is writable again), space
  (N-7 — waits with required/free bytes; `resume_job(force)` continues),
  live refusal (M-6), the cookie chain (A-4), the stale-engine update
  offer (E-3), the MKV note (F-3) and the history write with the PR 4/5
  fields plus the new `batch` id (H-2).
- **Quit + recovery (Q-10…Q-12).** `RunEvent::Exit` calls
  `queue.shutdown_quit()` (children killed as before, then the queue
  saved: running → paused, waiting → held). `queue.json` (app-data,
  atomic tmp+rename) holds unfinished jobs only; startup recovers,
  counts `recoveredPaused` for the "N downloads were paused — Resume
  all" banner, and starts NOTHING until an explicit action.
- **Events (Q-13).** `queueJob` (full row snapshot) / `queueRemoved` /
  `queueRecovered` on `download-event`, keyed by job id; the Rust
  throttle stays (≥100 ms / ≥1 %, per job). During the transition the
  queue ALSO mirrors the legacy `started`/`progress`/`finished`/`log`
  shapes for the most recently STARTED job so today's Download tab and
  its tests keep working; the mirror dies with the queue-UI PR.
- **Commands.** Eleven new `#[tauri::command(async)]` commands
  (`add_to_queue`, `add_playlist`, `pause_job`, `resume_job`,
  `cancel_job`, `retry_job`, `restart_job`, `pause_all`, `resume_all`,
  `dismiss_job`, `get_queue`) — the async gate stays green. Full
  interface for the UI PR documented in
  `docs/context/12_queue_engine.context.md`.
- **What went wrong:** the stall watchdog joined forever after a normal
  run (every attempt "stalled") — fixed with a finish signal; the
  recovery test hung on fixture jobs sharing one id, which exposed the
  real pause-races-resume finalize race — fixed with run generations;
  the default `browser` cookie profile made auth failures take the A-4
  no-cookie detour in tests — the affected tests now script both
  attempts.
- **Tests:** cargo 208 → **234** (+26 queue tests listed in the context
  file); vitest unchanged; `npm run build`, cargo test, clippy `-D
  warnings`, check-brand green locally. **CI:** green on this head —
  run `48942067285` (https://github.com/auxfix/winch/actions/runs/48942067285).

### PR 8 — queue UI (Q-14, Q-10/Q-11 UI, U-6, L-1…L-5)

Branch `feat/queue-ui`, stacked on `feat/queue` (`255ef5c`). The Rust half
is this entry; the UI half appends below when it lands.

- **§6.8's `postprocess_failed` retry is real now.** PR 7 followed the PR
  brief (transient = the three classes only) and left the table's
  Auto-retry "once" unimplemented; PR 8 replaces the retry condition with
  `queue::auto_retry_budget(class, transient, setting)`: the transient
  classes keep the setting's 0–5 budget (Q-8), `postprocess_failed` gets
  exactly ONE retry — the same 15 s first delay — independent of the
  setting. Test: `postprocess_failed_gets_exactly_one_retry_regardless_of_the_setting`
  (schedules 2 of 2, exhausts into failure with one history row); the
  class-table test no longer lists postprocess as "never retries".
- **File actions (L-1…L-5).** New `src-tauri/src/file_actions.rs`: the
  `SystemBridge` trait keeps every system call behind a seam (tests drive a
  fake, launch nothing); production `RealBridge` uses the opener plugin
  (`open_path`, `reveal_item_in_dir` — Explorer/Finder/the D-Bus
  `org.freedesktop.FileManager1` interface) and the clipboard-manager
  plugin (`write_text`). Commands (all `#[tauri::command(async)]`, thin
  wrappers in `lib.rs`, logic in the module):
  - `open_file(path: PathBuf) -> OpenOutcome | FileActionError`;
    `OpenOutcome` serializes as `"opened" | "noHandler"` — `noHandler` is
    the UI's cue to offer Show in folder (detected from SE_ERR_NOASSOC /
    the `open` crate's launcher failure, see `no_default_handler`);
  - `show_in_folder(path) -> RevealOutcome` (`"revealed" | "folderOpened"`)
    — selection where the system supports it, the parent folder as the
    fallback;
  - `copy_file_path(path) -> ()` — the full path on the clipboard.
  All three validate first: relative path →
  `{"error":"relativePath","path":…}`, missing file →
  `{"error":"notFound","path":…}` (L-5: `PathBuf` in, `Path::parent`,
  no hand-made joins). Capability: `opener:allow-open-path` +
  `opener:allow-reveal-item-in-dir` scoped to `$HOME/**` and `$DOWNLOAD/**`,
  `clipboard-manager:allow-write-text` (the JS never calls the plugins —
  it calls these commands).
- **Quit guard (Q-10, Rust half).** New `src-tauri/src/quit_guard.rs`: the
  pure `decide(guard_enabled, unfinished)` (unfinished > 0 → ask, 0 →
  quit) + the managed `QuitGuard` flag (OFF by default — behaviour is
  exactly the pre-guard exit path until the UI opts in). Commands
  `set_quit_guard(enabled)` and `confirm_quit()` (both async; the latter
  is `app.exit(0)` — `RunEvent::Exit` still runs `shutdown_quit()` and
  kills the live children). The run loop intercepts `CloseRequested`: with
  the guard on and unfinished jobs it calls `api.prevent_close()` and
  emits `quitRequested { unfinished: usize }` on `download-event`;
  `queue.unfinished_count()` feeds the count.
- **Tests:** cargo 234 → **245** (+1 retry policy, +5 quit guard,
  +5 file actions); vitest unchanged (no `src/` file touched); clippy
  `-D warnings` green. **CI:** green on the head `9dc323c` —
  [run 48962864872](https://github.com/auxfix/winch/actions/runs/48962864872).
- **UI half (this commit).** The Download tab is queue-first; the legacy
  single-download path is gone end to end. Full account:
  `docs/context/13_queue_ui.context.md`.
  - `src/components/queue/` — `types.ts` (the serde-camelCase `Job`
    mirror), `useQueue.ts` (`get_queue` + the job-keyed events; per-row
    100 ms progress coalescing with a leading edge — state changes bypass
    the throttle; snapshots merge, so a slow `get_queue` never wipes a
    row an event just added), `JobRow.tsx` (memoized row per Q-13:
    thumbnail placeholder with the `renderThumbnail` hook for the preview
    PR, title, platform badge, phase, indeterminate bar without a
    percentage (Q-5), bytes/speed/ETA, hold prose, retry countdown, the
    N-7 Continue-anyway prompt (`resume_job(id, force)`), the E-1 failure
    row (plain sentence, one primary action, raw output under Technical
    details), the A-4 guidance hint, the job menu (Restart from scratch /
    Show in folder / Copy file path), Open with the `noHandler` fallback
    (L-1), dismiss; Space on a focused row pauses/resumes; cancel asks
    only on an active job), `QueueList.tsx` (the Q-11 recovery banner →
    `resume_all`, the N-6 queue-wide folder-hold banner, collapsible
    batch headers "Playlist: {title} (finished of total)"). New
    `ConfirmDialog.tsx` (plain translucent backdrop, no blur) and
    `Tooltip.tsx` (CSS-only, hover + focus).
  - The primary button is "Add to queue" → `add_to_queue` (audio maps to
    the mp3 preset, video keeps the remembered preset via
    `derive_mode`); Enter adds immediately; Ctrl/Cmd+V anywhere in the
    tab outside a text field pastes into the field and calls the
    `onLinkPasted` hook, Esc calls `onCancelPreview` (both no-ops until
    the preview PR fills them); Ctrl/Cmd+1/2/3 switch tabs; `App.tsx`
    enables the quit guard at startup and answers `quitRequested` with
    "Quit? N downloads will be paused and can be resumed next time."
    (Quit → `confirm_quit`, Stay).
  - **Legacy removal.** `start_download`, `StartOutcome`, the `running`
    guard and the whole mirror are deleted: `QueueEvent` gained
    `Log { id, line, phase }` (narrative lines are job-keyed, feeding the
    active row's engine log), `DownloadEvent` lost
    `Started/Progress/Finished/Log` and gained `JobLog` + `AppLog` (the
    store-failure diagnostics no row owns). Dead with the path:
    `file_title`, `history_entry`, `presets::PRESET_IDS` (the
    every-preset-parses test owns its id list now) and the unused
    downloader imports; `proxy::mask` stays with `#[allow(dead_code)]` +
    a comment — it is X-5's rule and its tests live beside it; the UI
    masks in TS today, G-5 diagnostics will call it.
  - **Tests.** vitest 70 → **88** (download-tab and cookie-flow
    rewritten against the queue — coverage moved, not deleted;
    queue-ui.test.tsx new: rows per state, prompts, countdown, batch
    count, cancel confirm vs immediate, recovery banner, quit dialog,
    keyboard, labels/tooltips; app.test.tsx gained quit + Ctrl+1/2/3 and
    its two theme assertions sit inside `waitFor` now — they flaked once
    on a slow macOS runner because the effect applies the theme one tick
    after the label). cargo 245 → **243** (the mirror test and the
    mask-argv test went with their features); clippy `-D warnings`
    green. **CI:** green on the head `9dc323c` — [run 48962864872](https://github.com/auxfix/winch/actions/runs/48962864872).

### PR 9 — history (H-1…H-12, L-1…L-5)

Branch `feat/history`, stacked on `feat/download-ui` (`7b40756`). The Rust
half is this entry; the UI half appends below when it lands. Full account:
`docs/context/16_history.context.md`.

- **Entry model (H-2, H-10).** `HistoryEntry` gained the H-2 fields —
  `id`, `platform` ("youtube"/"instagram"/"vk"/"rutube"/"other"),
  `channel`, `durationSecs`, `thumbnailUrl`, `thumbPath`, `quality`
  ("1080p"…/"best"), `container` (the real file extension),
  `fileSize`, `status` ("completed"/"failed"), `startedAtMs`,
  `finishedAtMs` — beside the E-4/F-8/batch fields. The file stays ONE
  JSON array; everything `#[serde(default)]`. `load()` derives what
  0.0.x-shaped entries lack: a stable `legacy-<index>` id, the platform
  via the pure `infer_platform` (the offline `platform::classify`;
  unclassifiable → "other"), the status from `ok`, both times from the
  legacy `ts`. Test:
  `legacy_00x_entries_load_with_defaults_and_inferred_platform`
  (YouTube + VK links + a non-link).
- **Queue wiring (H-1, H-2).** `queue::Meta` and `Job` carry `channel`,
  `duration_secs` and the thumbnail URL from the metadata pass;
  `history_entry_for` fills the new fields (start = job creation ms,
  finish = the write moment, quality recomputed from the options,
  size = the engine's reported total). H-1 stays structural: only
  `finalize_completion`/`finalize_failure` call `write_history`;
  `cancelled_jobs_never_write_history` existed, added
  `paused_jobs_never_write_history`.
- **Capacity + thumbnail cache (H-3, H-2).** `HISTORY_MAX` 200 →
  **1000**; append evicts oldest first and deletes each evicted entry's
  cached thumbnail with it. A completed job's thumbnail is cached under
  app-data `thumbnails/<job id>` — fire-and-forget from the queue host's
  `write_history` through the ONE allowlisted door (`thumbnail.rs` grew
  `fetch_bytes`; `fetch` is a thin data:-URL wrapper over it with the
  same https + host allowlist + size cap). `load()` fills `thumbPath`
  from one `read_dir` when the cache file exists, so the tab works
  offline without rewriting the file. Ids are sanitized before they
  become paths (`thumb_path` refuses "", ".", "..", separators, NUL).
- **Commands (H-6…H-9), all `#[tauri::command(async)]`:**
  `check_history_files(ids)` → `[{ id, exists }]` in input order (H-6);
  `remove_history_entries(ids)` → removed count, records only (H-7/H-9);
  `clear_history()` → removed count, records only, files and cached
  thumbnails stay (H-9); `delete_history_file(id, mode, confirmed)` —
  "trash" moves the file to the system trash, "permanent" is refused
  with a typed error unless `confirmed: true`, the entry goes only after
  the file does. Typed errors (`DeleteFileError`, serde `tag = "error"`):
  `entryNotFound`, `noFile`, `fileMissing`, `noTrash`,
  `confirmationRequired`, `deleteFailed`, each carrying the path for the
  dialog. System calls sit behind the `TrashBridge` trait — production
  `RealTrash` is the `trash` crate (Recycle Bin / macOS Trash /
  freedesktop trash, so `has_trash` is true on all three first-class
  platforms), tests drive `FakeTrash`, including the no-trash platform.
- **Tests:** cargo 243 → **253** (history: legacy defaults + inference,
  eviction at 1,000, batched existence, remove/clear keep files, trash
  vs permanent behind the fake, permanent refused without confirmation,
  no-trash typed error, negative matrix, thumbPath fill; queue: the
  paused H-1 test). Frontend untouched (vitest 123). clippy
  `-D warnings` green. Not pushed at the time of writing — the UI half
  lands on this same branch and its run is the CI evidence for both.

- **UI half (same branch, two commits on top of `d1c0761`).** The tab is
  `src/components/HistoryTab.tsx` over a new `src/components/history/`
  (`HistoryRow` — the memoized row, `Thumb` — the cached-thumbnail
  loader, `types.ts` — the camelCase entry mirror plus `statusOf` /
  `whenOf` / `downloadOptionsFor` / `fileNameOf`, `format.ts` —
  relative/absolute time and duration). All prose lives in
  `src/strings.ts` (`HISTORY`, `HISTORY_CONFIRM`, `HISTORY_DELETE_
  ERRORS`, `TIME_REL`; S-5's lint gate enforces it). The tab stays
  mounted and refetches `get_history` on the `active` prop (rule 3).
  - Rows (H-4): cached thumbnail through the new `load_cached_thumbnail`
    command (session-cached in JS; a missing, refused or broken one
    leaves a neutral placeholder — never a remote fetch, rule 17),
    platform badge, channel, preset/quality/container line, size,
    duration, relative time ("12 min ago") or an absolute date after a
    week, status dot; failed rows show the stored classifier sentence
    with the engine output behind the Technical details expander.
    0.0.x-shaped entries (no new fields) render with defaults (H-10).
  - Search / filters / sort (H-5): title/channel/link search as you
    type; platform, status and audio/video filters, combinable;
    newest (default) / oldest / largest / title sorts; every active
    filter is a removable chip; "Nothing matches" empty state.
  - Missing files (H-6): ONE `check_history_files` call with the current
    page's ids only, re-issued when the page composition changes
    (activation, refetch after actions, Show more). A row whose file is
    gone is dimmed, marked "File missing", loses Open and gains
    Re-download; Remove stays in its menu.
  - Actions (H-7): Open (L-1: `noHandler` says so on the row, Show in
    folder stays offered — the queue's outcome shape), Show in folder,
    Copy link (the clipboard plugin's `write_text`, capability already
    granted — no new backend command), Copy file path, Download again /
    Re-download through `add_to_queue` with the entry's own settings
    (stored preset label mapped back to its id; quality "1080p" → the
    resolution cap; legacy audio/video mode falls back like the queue).
  - Delete safety (H-8): "Delete file and remove" opens the confirmation
    with Move to trash as the primary (safe) choice and Delete
    permanently behind a SECOND dialog that names the file — only that
    passes `confirmed: true`; `ConfirmDialog` grew an optional second
    choice (`altLabel`/`onAlt`) for exactly this. Typed backend errors
    render as sentences; `noTrash` says nothing was deleted,
    `fileMissing` marks the row and points at Remove.
  - Bulk (H-9): per-row checkboxes, select-all on the page, Remove
    selected, Remove all failed, Clear history — each behind one
    confirmation whose text says the files stay on disk.
  - Pagination (H-11): 50 per page with Show more; rows are memoized and
    keyed by entry id, so a check or selection change re-renders only
    its rows and 1,000 entries stay smooth.
- **UI tests:** vitest 123 → **145** (22 new): rows from the new shape
  and from 0.0.x defaults, search narrows / nothing matches, filter chip
  appears and removes, size sort order, Show more of 120 / none when
  everything is visible, `load_cached_thumbnail` only for rows with a
  cached copy, activation checks exactly the page's ids, re-download
  options mapping, noHandler sentence, trash call shape, the permanent
  two-step (no command before the second dialog, then `confirmed: true`),
  `confirmationRequired` never deletes silently, `noTrash`/`fileMissing`
  sentences, remove-selected ids, clear asks first.

### PR 11 — release job: manifest, mirror, notification (C-5…C-7, S3-1…S3-6)

Branch `ci/release`. Details in `docs/context/14_release_job.context.md`;
**CI:** green on the head `6c050f1` — [run 48964523144](https://github.com/auxfix/winch/actions/runs/48964523144) (the rehearsal built and validated the manifest from this run's real artifacts).

- **The manifest (R-5, R-6).** `scripts/release-manifest.mjs` (plain
  node 22, no dependencies) builds the schema-1 document from the verified
  artifacts (`bytes`/`sha256` read from the files and cross-checked against
  `SHA256SUMS`), the release metadata and the new YAML-ish front matter of
  the notes (`title`, `highlights`, `requirements`, `screenshots` between
  `---` lines — stripped before the notes reach GitHub). It merges
  idempotently by tag with the previous `latest.json` from the `releases`
  branch, writes `latest.json` (all releases, newest first) and
  `releases.json` (last 20) + the per-release fragment
  `releases/<tag>/release.json`, and validates with the same rules the
  landing's `src/lib/releases.ts` enforces. The universal DMG is recorded as
  `x86_64` with an `archNote` ("universal binary: x86_64 + arm64") — the
  landing schema tolerates the extra key.
- **The previous-release trap.** The commit log used to diff against the
  newest *tag*; `v0.0.2` is a tag without a release, so v0.1.0's notes would
  have been almost empty. The previous release is now derived from
  `gh release list` (newest published release by version), not `git tag`.
- **The pipeline order** in `ci-release.sh` after the publish: mirror upload
  (optional, artifacts, immutable) → manifest build with the checked mirror
  links → publish to the `releases` branch (throwaway-index force push, the
  ci-report technique) → `latest.json` attached to the release (C-11) →
  mirror of the manifests → CDN purge (optional) → `repository_dispatch` to
  `auxfix/winch-site` (optional). The rehearsal exercises the manifest path
  (build + validate, publishes nothing) on every branch push.
- **Mirror, stub-verified.** `scripts/mirror-upload.sh` (AWS CLI, generic
  S3 endpoint; `name<TAB>url<TAB>ok` table; a link enters the manifest only
  when its public URL answered) and `scripts/mirror-purge.sh` (Selectel
  cache/tasks shape as on the landing; the auth header could not be
  re-confirmed from the provider docs — generic, overridable via
  `authHeader`). `scripts/test-mirror.sh` runs both against stub
  `aws`/`curl` binaries in the frontend job; no cloud resources exist.
- **What went wrong:** the stub `curl` in `test-mirror.sh` initially picked
  the wrong "URL" (`-w '%{http_code}'`'s format string looks like a bare
  argument) — the stub now skips option values when scanning; the `check`
  helper's command substitutions needed `[ ... ]` wrapping (bare
  `$(…) -eq 5` evaluates to a command named "5").
- **Tests:** vitest 70 → **86** (+16 manifest tests: front matter, real
  fixture bytes/sha256, merge idempotence, truncation, validation, mirrors
  only for ok rows); 15 test-mirror checks; `bash -n` on all touched
  scripts; the release script dry run + publish + edit-in-place exercised
  against a stub `gh` in a scratch repo (previous release v0.0.1, not the
  childless v0.0.2). The real mirror and dispatch run only when the owner
  adds the secrets — stub-verified, not proven against Selectel.

- **PR / CI:** [#36](https://github.com/auxfix/winch/pull/36) merged as `2cdf70c`;
  [run 48973848976](https://github.com/auxfix/winch/actions/runs/48973848976)
  green on every job (attempt 2: attempt 1 hit two macOS-only flakes, both
  fixed — `docs/context/17_live_run_fixes.context.md`).

### fix — missing browser cookie store

Branch `fix/cookie-store`, stacked on `feat/history` @ `98d24e4`.

- **Found by the live end-to-end run on 2026-12-12.** A fresh profile with
  default settings (cookie source = the browser) on a machine WITHOUT a
  Chrome profile: pasting a public Rutube link failed the preview with
  `ERROR: could not find chrome cookies database in "/home/u/.config/google-chrome"`
  behind the generic "Something went wrong. Try again" card — the phrase
  sat in no phrase table, so `errors::classify` returned `unknown`, A-4's
  retry-once-without-cookies chain never fired, and the metadata preview
  had no fallback at all. Every preview (and most likely every download)
  failed for that user, and nothing the user could do would fix it.
- **Classification (E-1…E-3).** New family in the ONE phrase table
  (`errors.rs`): `could not find <browser> cookies database`,
  `failed to copy … cookies database`, `could not copy … cookie` —
  two-fragment rows matched with the new `has_all` helper, so every
  browser name the engine prints lands in the family. Checked BEFORE the
  io-shaped buckets: a copy failure carries "permission denied"/"os
  error" fragments that belong to the store, not to the download folder
  (the first GREEN run caught exactly that — `PermissionDenied` won).
  The result KEEPS class `AuthRequired` — that class is precisely what
  arms A-4's fallback in the queue (and history's E-3 update-engine
  offer); a dedicated class would duplicate the frontend's class map for
  no user-visible gain — but carries its own sentence ("The configured
  browser's cookie store was not found on this computer.") and the
  `OpenSettings` action, because signing in cannot fix a store that is
  not there. A present-but-busy store ("cookie database is locked") is
  NOT the family: it keeps the generic sign-in sentence.
- **Download path (A-4).** The existing retry chain fires for this case
  and logs a line the user can read in the live engine log: "Browser
  cookie store not found on this computer — the job continues without
  cookies" (the generic "Cookies unavailable — …" line stays for other
  auth-shaped failures).
- **Preview path.** `fetch_metadata` probes through the new
  `metadata::run_with_browser_fallback`: a browser cookie source that
  fails in this family is probed EXACTLY ONCE more without the browser
  flag — same request id, same 25 s timeout, same cancel rules, so a
  cancelled or timed-out first attempt never retries. Any other failure,
  and a cookies.txt/"none" source, never retry. If the retry fails too,
  the preview shows the classified plain sentence; the raw line stays in
  the technical details (`MetadataError` shape unchanged — backward
  compatible with `usePreview`/`PreviewCard`).
- **Tests:** cargo 257 → **266** (+4 classifier tests, incl. the
  store-exists-but-locked negative and the `is_cookie_store_missing`
  predicate; +3 preview fallback tests with a scripted probe that counts
  attempts and inspects argv; +2 queue state-machine tests with the fake
  runner now recording each attempt's argv — attempt 1 carries
  `--cookies-from-browser chrome`, attempt 2 does not; the negative case
  fails after exactly two attempts with the AuthRequired sentence in
  history). vitest unchanged at 145 (no frontend change needed). RED
  first: 6 unresolved-symbol errors from the new tests, then the
  placement bug above, then all green. `downloader::should_retry_without_cookies`
  untouched — its legacy unit tests stay green.

### fix — stale queue snapshot, folder hold by event

Same branch (`fix/live-run`), found by the same live end-to-end run on
2026-12-12.

- **Found by the live run.** A job whose download folder does not exist was
  held correctly by the backend (`queued` + `held: true` + `holdReason:
  "folder_not_writable"` + `block.kind: "folder_not_writable"`, and
  `queue.json` proves it was saved), but the window kept showing the row as
  "Starting" with an indeterminate bar for minutes — no hold prose, no
  folder banner.
- **Cause.** In `useQueue`, `add_to_queue` answers with a snapshot taken in
  the backend's `tick()` right after dispatch (state `preparing`); the
  worker's held event is emitted microseconds later and reaches JS BEFORE
  the command's response, and `applySnapshot` merged the stale snapshot
  over the newer event unconditionally. The same masking hit every instant
  verdict after a command (an instant failure, an instant hold). And the
  queue-level `hold` was only ever taken from snapshots — a hold that
  arrived by event was invisible until some later snapshot. Tauri delivers
  events and command responses on different channels, so the fix cannot
  depend on arrival order.
- **Rule A — a response is never newer than the events logged while its
  command was in flight.** Every queue command (and the initial and the
  refreshed `get_queue`) records an `InFlightRequest { seq, log }` at
  dispatch; every `queueJob`/`queueRemoved` event that arrives while it is
  in flight is appended to that log (events still apply immediately, the
  Q-13 progress throttle is untouched). When the request's snapshot is
  applied, its logged events are applied AGAIN in arrival order on top of
  it (`replayEvent`, forced past the progress throttle so a replayed state
  change lands at once). The old merge rule survives: a slow `get_queue`
  never wipes a row an event just added.
- **Rule B — the folder hold can arrive by event.** A `queueJob` event with
  `held && holdReason === "folder_not_writable"` sets the queue-level hold
  at once (the banner appears without waiting for a snapshot) and stamps
  `folderHoldSeq` with the post-increment event counter. A snapshot whose
  request predates that stamp cannot clear the hold; a snapshot requested
  after the event applies its own `hold` as today — that is how the banner
  disappears once the folder works again
  (`DownloadTab.pickDownloadFolder` calls `actions.refresh()`).
- **Rutube thumbnails (same run).** `pic.rtbcdn.ru` — the CDN host Rutube
  pages actually embed — was missing from `thumbnail.rs`'s allowlist, so
  the preview and the history showed an empty placeholder. Added as the
  exact allowlist entry (never the CSP, rule 17); `rtbcdn.ru` itself and
  `pic.rtbcdn.ru.evil.example` stay refused.
- **Tests.** New `tests/queue-order.test.tsx` (vitest + jsdom, deferred
  invokes, events driven by hand, harness = `useQueue` + the real
  `QueueList`): 145 → **150** (+5: the hold event cannot be hidden by the
  stale add response, an instant failure cannot be un-failed, pause_job and
  dismiss_job replay the events that beat them, a later `get_queue`
  requested after the hold event lifts the banner, and a control: a
  genuinely newer snapshot is not clobbered by an older event). RED first:
  `Unable to find an element by: [data-testid="queue-folder-hold"]` — the
  event hold never reached the banner. cargo stays **266** (the new host's
  positive and negative assertions live in the two existing allowlist
  tests). One subtlety the first GREEN run caught: `folderHoldSeq` must
  record the counter AFTER the increment — the held event and the in-flight
  request can carry the same counter value, and `>` on equal values would
  have let the stale snapshot clear the hold anyway.

### fix — live-run follow-ups: row label, resume on a recovered row, file size in history, test-harness bound

Same branch (`fix/live-run`), found by the live end-to-end run on
2026-12-12 (two real downloads through the built AppImage on Xvfb).

- **A finished row said "Downloading".** `finalize_completed` leaves the
  job's last engine phase (`download`) on the job and `JobRow.phaseLabel`
  preferred the phase over the state. A terminal job is now labelled by its
  state (Completed / Failed / Cancelled); an active one still shows the
  engine phase.
- **A recovered waiting row could not be resumed with the mouse.** After a
  restart a waiting job is `queued` + `held` ("will stay paused until you
  resume it"), and the row offered only Pause and Cancel (found by pausing
  and then resuming it by hand). A queued, held row that is not merely
  waiting for a platform slot now offers Resume, and Space resumes it.
- **History recorded the wrong size.** `history_entry_for` stored
  `job.bytes_total` — the stream yt-dlp pulled, not the result: a 10 MB mp3
  (converted from a 1080p source) was recorded as 400 MB. The entry now
  carries the size of the finished file on disk and falls back to the
  streamed total only when the file cannot be stat'ed.
- **A flaky bound in the queue test harness.** `Harness::wait` gave every
  state-machine case 2 s of real time; on a loaded macOS runner the stall
  case (a scripted hang) ran out of it (run 48973848976 attempt 1, "class
  stall: terminal or retry-wait reached"; attempt 2 passed without a code
  change). The bound is 10 s now — it is a bound, not an assertion: a
  passing case still returns as soon as its predicate holds.
- **The job's own metadata probe had no cookie fallback.** The first fix
  covered the preview and the download, not the third call site: the queue's
  `probe_metadata` still ran without it, so on the fixed build (default
  cookie source, no Chrome) the download succeeded but the file was named
  after the URL and no thumbnail was cached. It now goes through the same
  `metadata::run_with_browser_fallback`. Verified by the live run only —
  the wiring in `lib.rs` has no unit test of its own.
- **Thumbnails ignored the proxy.** On this network `i.ytimg.com` answers
  only through the proxy: a YouTube download worked (the engine got the
  proxy) but its row in History had no thumbnail — `thumbnail::fetch_bytes`
  always connected directly. A thumbnail fetch now goes through the same
  proxy resolution as that platform's downloads (`proxy::effective`: the
  platform override, else the global proxy; the platform is read from the
  image host). Pure tests for the host table and the resolution; the live
  check of the cached YouTube thumbnail is recorded in
  `docs/verification.md`.
- **Counts.** vitest 145 → 153, cargo 257 → 270 across the five fix
  commits on this branch.

### PR 12 — release prep (C-8, C-9, D-1…D-3)

- Version `0.1.0` in `package.json`, `src-tauri/tauri.conf.json`,
  `src-tauri/Cargo.toml`, `src-tauri/Cargo.lock` and `package-lock.json`.
- `.github/release-notes/v0.1.0.md`: front matter for the manifest (title,
  highlights, requirements per system, screenshots), the `<!-- pipelines -->`
  line, what is new since 0.0.1, install notes per system, the unsigned
  warning, licensing, the "If you installed yt-ui 0.0.1" note. Three
  screenshots in `.github/release-notes/v0.1.0/`, taken from the built app
  after real downloads. The notes file joins the brand gate's allowlist for
  that one required old-name mention.
- `docs/verification.md` — the record the release checklist requires and
  nobody had written: every live row (host, link kind, preset, result,
  engine, date), the defects the run found, and what could not be verified
  from this network.
- README: the v0.1.0 feature list, screenshots, the platform table, links
  to the project site (D-2).
- `THIRD-PARTY-LICENSES.md`: 563 crates; every declared licence re-read
  from crates.io on 2026-12-12; the "no LGPL anywhere" sentence corrected —
  `r-efi` offers LGPL-2.1 as one of three alternatives and the MIT option
  applies (D-1).
- `AGENTS.md`, this file, `docs/context/16` and `17` (D-3).
- PR 10 (`feat/ui-polish`) sacrificed under §9: issue
  [#38](https://github.com/auxfix/winch/issues/38) lists the design system,
  the contrast gate, the motion rules and the About box.
- **Counts:** vitest 34 (v0.0.1) → 123 (before PR 6) → **153**; cargo 77 →
  243 → **270**.
- **CI:** pending — link added once green.

