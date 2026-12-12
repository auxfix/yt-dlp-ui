# PLAN.md — Winch (product decisions)

A Tauri desktop GUI around yt-dlp: one link in, a file on your disk — YouTube, Instagram, VK, Rutube and every other site yt-dlp supports.

## Status

- **Stage:** v1 shipped (v0.0.1, Linux). **v0.0.2** added the Windows and
  macOS pipelines and made all three platforms first-class. **v0.1.0**
  (2026-12-12) is the first stable release under the new name: platforms,
  formats, the queue, authorization, proxy, errors and history with file
  actions; the ui-polish PR was sacrificed (issue #38).
- **Built via:** grill-me interview — all decisions below are locked.
  Changes since are dated and listed under "Decision log" at the end.

## Locked decisions

| Decision | Choice |
| --- | --- |
| Framework | Tauri v2 |
| Frontend | React + Vite + TypeScript |
| OS targets | **Linux, Windows and macOS**, all first-class (three CI pipelines; macOS ships one universal DMG for Apple Silicon and Intel, macOS 12+) |
| Engine delivery | **B — bundle**: yt-dlp, ffmpeg/ffprobe, and deno shipped in the installer |
| Licensing | App MIT · yt-dlp Unlicense · ffmpeg/ffprobe **GPL-3.0-or-later** (`--enable-gpl --enable-version3` builds) · deno MIT · ffplay never bundled |
| Cookie strategy | (i) `--cookies-from-browser chrome` → on failure, cookies.txt file picker |
| Download concurrency | One at a time; Download button disabled while running |
| Cancel | Not in v1 (stuck download = quit app) |

### The B + "Update engine" reconciliation

Bundled yt-dlp goes stale in weeks (bot-detection moves weekly). Settings therefore includes an **"Update engine"** button: it downloads the latest **nightly** yt-dlp into app-data, and the app **prefers the app-data engine over the bundled one**, falling back to the bundled copy if the download fails. Bundled = baseline, app-data = fresher override.

### Rejected / deferred

- Cookies don't "expire every 10 minutes" — the failing is YouTube **bot-detection** ("Sign in to confirm you're not a bot"). Mitigation baked into defaults: live Chrome cookies + `--impersonate chrome` + recent engine (nightly updater).
- No Firefox cookie source in v1 (v1.1 candidate).
- No playlists, no queue, no cancel, no quality/bitrate pickers, no auto engine update-check.

## Architecture

```
┌─ Tauri v2 app ──────────────────────────────┐
│  React webview (Download | History, gear)   │
│        │ invoke()                           │
│  Rust commands:                             │
│   start_download(url, mode)                 │
│   get/set settings                          │
│   pick_cookie_file                          │
│   update_engine, engine_version             │
│        │ spawn                              │
│  yt-dlp (sidecar, --newline) + ffmpeg/deno  │
└─────────────────────────────────────────────┘
```

- Rust parses yt-dlp `--newline` stdout → progress % events → UI.
- Settings persisted as JSON in app-config dir (save path, cookies.txt path).
- History persisted as JSON in app-data dir.

## UI spec (v1)

**Tabs: `Download` | `History`, plus gear icon → Settings panel.**

### Download tab
- URL address field
- mp3 / video toggle
- Download button
- While running: **spinner + live %** (parsed from `--newline`)
- Button disabled while a job runs (queue = 1)
- Error: short one-line red message + full yt-dlp stderr collapsed in a `<details>`
- Success: reflected via history entry

### History tab
- Passive list only: title, type icon (mp3/video), timestamp, status
- Persisted across restarts
- No click-actions in v1

### Settings (gear panel)
- Save path (native folder picker)
- Cookies: current source status + "pick cookies.txt" re-pick button
- Engine: version shown + "Update engine" button (nightly → app-data)

## yt-dlp invocation flags (baked)

- `--newline` (progress parsing)
- `--impersonate chrome`
- Cookies: `--cookies-from-browser chrome`; on failure → `--cookies <picked file>`
- mp3: default yt-dlp mp3 preset (`-x --audio-format mp3`) — no bitrate picker
- video: `best`, capped ≤1080p (`-S res:1080`) — 4K intentionally excluded
- Filename template: `{title}`

### Cookie failure UX chain

1. Try `--cookies-from-browser chrome` (both OSes).
2. On failure → UI banner: "Couldn't read Chrome cookies. Pick your cookies.txt" → file picker → path saved in settings, used as `--cookies`.
3. If Chrome is running on Windows and blocks the cookie DB → same banner, message says "Close Chrome and retry, or use cookies.txt."

## Bundling

- Per-target binaries: `yt-dlp_linux` (Linux) / `yt-dlp.exe` (Windows) /
  `yt-dlp_macos` (already universal), ffmpeg + ffprobe (yt-dlp/FFmpeg-Builds on
  Linux and Windows; ffmpeg.martin-riedl.de release builds on macOS, joined
  with `lipo`), deno (both macOS architectures joined with `lipo`).
- Every download is verified against the upstream SHA-256 at build time;
  each release publishes `SHA256SUMS` for its own artifacts.
- Installer stays as small as bundling allows (~300MB+ accepted trade-off).

### Build-day verification checklist (#1 risk)

- [ ] Linux standalone build ships `curl_cffi` (needed for `--impersonate chrome`); if not, switch binary asset or adjust flags.
- [ ] Linux build ships `secretstorage` (needed to decrypt Chromium cookies via Gnome keyring).
- [ ] `yt-dlp-ejs` + bundled deno works (full YouTube support requires a JS runtime).
- [ ] Windows: Chrome app-bound encryption / cookie DB lock handling → fallback banner path works.
- [ ] Engine works when Chrome is running (or clean error path).

### v0.0.2 pipeline verification (automated, every push)

- [x] Linux: AppImage unpacks and installs as `.deb`; engine runs from `usr/lib/<product name>/engine`.
- [x] Windows: NSIS installer installs silently per user; engine runs from `<install>\engine`.
- [x] macOS: DMG passes `hdiutil verify`; app and engine binaries are universal; none needs a newer macOS than declared (12.0); `codesign --verify --deep --strict` passes; engine runs from `Contents/Resources/engine` (first green on `2856a13`, run 48838490791).
- [ ] A real download started from the GUI on Windows and macOS (the pipelines verify the packaged engine, not the GUI session).

## PLAN v2 — v0.1.0 scope (supersedes the v1 locks)

Proposed by the owner's request of 2026-12-11 and accepted through issue #26
("PLAN v2 — supersede the v1 locks for v0.1.0"); delivery plan and full
contract: [`ASSIGNMENT-v0.1.0.md`](ASSIGNMENT-v0.1.0.md). Where this section
contradicts the v1 text above, **this section wins**.

| v1 lock | v0.1.0 | Reason |
| --- | --- | --- |
| Linux and Windows only | Linux, Windows and macOS | already built and green |
| One download at a time | A queue: 2 parallel, 1 per platform | many links, many platforms |
| No cancel | Pause, resume, cancel, retry | a stuck download must not mean quitting |
| Video capped at 1080p, no quality choice | Presets and resolution choice up to 4320p | "output format setup" |
| mp3 or video toggle | Six output presets plus custom | same |
| One global cookie source, Chrome first | A source per platform, same failure chain | Instagram and VK need their own login |
| No playlists | Playlists as batches of jobs | requested |
| History is a passive list of 200 | Searchable history of 1,000 with actions | requested |
| Fixed `{title}` name | Configurable template and subfolders | requested |
| YouTube only | Four first-class platforms plus everything else | requested |

Unchanged: Tauri v2 with React; the bundled engine with the nightly override;
updating the engine is a manual button; no phone-home; MIT for the app's code.

## Definition of done (v1)

(Superseded for v0.1.0 by the assignment's definition of done, §13.)

Fresh install on Linux, **Windows** and **macOS** → paste a YouTube URL → press Download → reliably get the mp3 or video wanted, even while YouTube throws bot-checks. The only manual step ever is pointing at a cookies.txt when Chrome-reading breaks.

## Milestones

1. Scaffold Tauri + React; tabs skeleton; settings JSON read/write.
2. Spawn yt-dlp; parse `--newline`; progress % events to webview; completion detection; stderr capture.
3. Cookie chain + fallback flow + cookies.txt picker + persisting it.
4. History JSON + History tab.
5. Bundle ffmpeg + deno; verify impersonate/cookie deps; Windows + Linux builds.
6. Definition-of-done test pass on both OSes.

## Known trade-offs (accepted, not open)

- Bundled engine goes stale; mitigated by the nightly "Update engine" button.
- No cancel button — stuck download requires quitting the app.
- Queue of 1; no playlists.
- Engine auto-update is manual (button only), no check on launch.
- Builds are not code-signed: Windows SmartScreen and macOS Gatekeeper each
  show a one-time warning. The signing hooks are wired in CI and switch on
  when certificates are added as repository secrets.

## Decision log
- **2026-12-11** — **PLAN v2 accepted (issue #26)**: the ten v1 locks above
  are superseded for v0.1.0 by the table under "PLAN v2"; platform-neutral
  rebrand to **Winch** (`com.auxfix.winch`, repo `auxfix/winch` after the
  rename), with `brand/brand.json` as the single source of truth and
  `scripts/check-brand.sh` enforcing it in CI.


- **2026-10-19** — plan locked (grill-me interview).
- **2026-12-09** — v0.0.1 released, Linux only ("start with Linux"; Windows
  pipeline deferred).
- **2026-12-11** — v0.0.2 scope: Windows and macOS pipelines added, all three
  platforms first-class. License of the bundled ffmpeg corrected from
  "GPL-2.0-or-later" to **GPL-3.0-or-later** (the binaries were
  `--enable-version3` builds all along; the docs were wrong). "Update engine"
  fixed so an updated yt-dlp keeps using the bundled ffmpeg/ffprobe/deno.
- **2026-12-11** — macOS is **12+**, not 11+: the macOS ffmpeg/ffprobe and
  deno builds declare a 12.0 deployment target, so the bundle does not claim
  an older system than its own binaries support. macOS ffmpeg comes from
  ffmpeg.martin-riedl.de (no macOS builds from yt-dlp's FFmpeg-Builds).
- **2026-12-11** — **unsigned v0.0.2**: SmartScreen and Gatekeeper each show
  a one-time warning; signing and notarization switch on with repository
  secrets and were left as hooks, untested.
- **2026-12-12** — **v0.1.0, corrections from the live run** (PR #37,
  `docs/context/17_live_run_fixes.context.md`): a missing browser cookie
  store classifies as `AuthRequired` and every call site — preview, the
  job's metadata probe, the download — retries once without the browser
  flag; a command's response is never applied over events logged while the
  command was in flight; history records the finished file's size, not the
  streamed total; thumbnail fetches use the platform's proxy resolution
  (override, else global). PR 10 (ui-polish) was sacrificed under §9.

