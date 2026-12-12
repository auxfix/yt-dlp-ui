# Winch

A small desktop GUI around [yt-dlp](https://github.com/yt-dlp/yt-dlp) — pull videos in, keep them: paste a link from YouTube, Instagram, VK, Rutube or any other supported site, get the mp3 or video on your disk. Personal-use MVP, built with **Tauri v2 + React + TypeScript**, for **Linux, Windows and macOS**.

Every release carries the whole engine set inside — yt-dlp (nightly), ffmpeg, ffprobe and deno — so the installer is plug and play: download, install, paste a link.

## Screenshots

| Download | History | Settings |
| --- | --- | --- |
| ![The Download tab](.github/release-notes/v0.1.0/download.png) | ![The History tab](.github/release-notes/v0.1.0/history.png) | ![The Settings tab](.github/release-notes/v0.1.0/settings.png) |

## Features

- **Paste a link, see what it is** — a preview with title, channel, duration and thumbnail is checked before anything is added; a playlist comes up as a checklist.
- **A persistent queue** — add many links and they download one after another; pause, resume, cancel, retry. Unfinished jobs survive a quit or a crash, and Winch asks before it closes with work in the queue.
- **Platforms** — YouTube, Instagram, VK and Rutube are recognised from the link, each with its own cookie source and error messages; every other site yt-dlp supports works as "any other site".
- **Six output presets** — Audio · MP3, Audio · M4A, Audio · original, Video · Universal MP4, Video · Best quality (capped at 1080p) and Custom.
- **Files where you want them** — a filename template (`{title}`, `{channel}`, `{quality}`, …), names that are safe on all three systems and never overwrite each other, a free-space check before each download.
- **History you can work in** — search, filter and sort past downloads; open the file, show it in its folder, copy the link or the path, download again, send a file to the trash.
- **Sign-in help** — cookies per platform (from the browser or a `cookies.txt` file), a validation of the cookies file, a warning when a video needs a login. Winch never bypasses a login wall: it is a yt-dlp front-end, and the cookies are yours.
- **Proxy** — one proxy for everything or a per-platform override; credentials are masked wherever a proxy is displayed.
- **Errors in plain language** — every failure becomes one sentence, one action and a retry button only where a retry can help; the live engine log stays visible.
- **Preflight check on launch** — missing engine/ffmpeg/ffprobe/deno are listed with fix hints, Download stays disabled, and Recheck re-runs the check.
- **Update engine** pulls the newest yt-dlp nightly into app-data; it overrides the bundled yt-dlp while the bundled ffmpeg/ffprobe/deno stay in use.
- **Dark and light theme**, keyboard first: `Ctrl/Cmd+V` pastes a link, `Enter` adds it, `Ctrl/Cmd+1/2/3` switch tabs, `Space` pauses or resumes the focused job.
- **Three installers, one engine set** — a Linux AppImage and `.deb`, a Windows installer and a macOS universal DMG, each built, smoke-checked and published by its own CI pipeline.

## Platforms

| Platform | Recognised from | Sign-in | What was verified |
| --- | --- | --- | --- |
| YouTube | `youtube.com`, `youtu.be`, `youtube-nocookie.com` | optional: browser cookies or `cookies.txt` | anonymous video, audio-only, best quality and playlists — yes; login-only videos — covered by tests with recorded engine output, not by a live run |
| Instagram | `instagram.com` | a login is usually required: browser cookies or `cookies.txt` | the login wall itself — yes; a download with cookies — covered by tests with recorded engine output, not by a live run |
| VK | `vk.com`, `vk.ru`, `vkvideo.ru` | optional | the real failure shapes (restricted, deleted) — yes; an anonymous download — not verifiable from the build network |
| Rutube | `rutube.ru` | optional | an anonymous video and the "video missing" failure — yes; playlists and format variants ride the generic path |
| Any other site | everything yt-dlp supports | per site | whatever yt-dlp can do with the link |

The evidence behind every row is in [`docs/platforms.md`](docs/platforms.md). Guides
(the cookie guide, for example) and the licence overview live on the
[project site](https://auxfix.github.io/winch-site/).

## Install

Grab the artifact for your system from the [latest release](https://github.com/auxfix/winch/releases/latest):

| System | Artifact | Good to know |
| --- | --- | --- |
| Linux (x86_64) | `Winch_<version>_amd64.AppImage` or `.deb` | AppImage: `chmod +x` it and run; needs WebKitGTK 4.1, which current desktop distros ship. `.deb`: `sudo apt install ./Winch_<version>_amd64.deb`. |
| Windows 10/11 (x64) | `Winch_<version>_x64-setup.exe` | Installs per user, no admin rights needed. Needs the Microsoft Edge WebView2 Runtime, which the installer downloads if the machine lacks it. |
| macOS 12+ | `Winch_<version>_universal.dmg` | One DMG for Apple Silicon **and** Intel: open it and drag **Winch** to **Applications**. |

Every release also carries a `SHA256SUMS` file (`sha256sum -c SHA256SUMS` on
Linux, `shasum -a 256 -c SHA256SUMS` on macOS).

The builds are **not code-signed** yet (no certificates), so each OS shows its
own one-time warning for an unknown publisher:

- **Windows** — SmartScreen: "Windows protected your PC" → **More info** →
  **Run anyway**.
- **macOS** — Gatekeeper: "Apple could not verify Winch is free of malware" →
  open **System Settings → Privacy & Security**, scroll to the security
  section, click **Open anyway** and confirm once. (Or strip the quarantine
  flag in Terminal: `xattr -cr /Applications/Winch.app`.)
- **Linux** — no warning.

Signing is wired up in CI and switches on automatically once signing
certificates are added to the repository secrets.

## Getting set up

Tauri's [prerequisites page](https://tauri.app/start/prerequisites/) covers the platform list; the short version:

- **All platforms:** Node.js 22, npm, Rust (stable; MSVC toolchain on Windows).
- **Linux:** `libwebkit2gtk-4.1-dev` (Debian/Ubuntu) or `webkit2gtk-4.1` (Arch), plus `binutils` and `patchelf` for the AppImage.
- **macOS:** Xcode command line tools, and for the universal build
  `rustup target add aarch64-apple-darwin x86_64-apple-darwin` plus `nasm`
  (`brew install nasm`) for the x86_64 slice.

Then, from a fresh clone:

```bash
npm install
```

### Engine binaries (one per build OS)

The engine set is fetched by an OS-aware script — run it for the OS you build on:

```bash
bash scripts/fetch-engine.sh linux     # or: windows (Git-Bash), macos
```

It pulls the yt-dlp nightly, ffmpeg + ffprobe and deno into
`src-tauri/engine/`, verifying every download against the SHA-256 published
upstream. On macOS it also joins both architectures into universal binaries
with `lipo`. The binaries are build-day inputs: they are gitignored and never
committed.

### Building

```bash
npm run tauri build -- --bundles appimage,deb                              # Linux
npm run tauri build -- --target x86_64-pc-windows-msvc --bundles nsis      # Windows
npm run tauri build -- --target universal-apple-darwin --bundles dmg       # macOS
npm run tauri dev                                                            # dev mode (engine = bare `yt-dlp` on PATH)
```

The bundles land in `src-tauri/target/<target>/release/bundle/`.

### Linux/Wayland note

The app sets `WEBKIT_DISABLE_DMABUF_RENDERER=1` at startup unless you already set it. Without it, WebKitGTK on some Wayland/GPU stacks crashes with `Gdk-Message: Error 71 (Protocol error) dispatching to Wayland display`. If you want GPU compositing back, set the variable yourself (any value, e.g. `0`) before launching; we skip the override when it's present.

## Architecture

```
┌─ Tauri v2 app ────────────────────────────────────────────┐
│  React webview (Download | History | Settings)            │
│        │ invoke() / download-event                        │
│  Rust commands: get/set settings · set cookie file ·      │
│   start_download · get_history · health_check ·           │
│   engine_version · update_engine                          │
│        │ spawn                                           │
│  yt-dlp ── ffmpeg / ffprobe (media) · deno (YouTube JS)  │
└───────────────────────────────────────────────────────────┘
```

- `src/App.tsx` — shell (topbar, theme toggle, tabs, preflight banner); all tabs stay mounted so an in-flight download survives tab switches.
- `src/components/` — the three panels.
- `src-tauri/src/lib.rs` — Tauri commands, the `download-event` channel, engine resolution.
- `src-tauri/src/downloader.rs` — argv builder, `--newline` parsers, the subprocess runner.
- `src-tauri/src/engine.rs` / `health.rs` — which yt-dlp runs and where its sibling tools come from; the preflight.
- `src-tauri/src/settings.rs` / `history.rs` / `updater.rs` — JSON stores and the nightly updater.

**Which engine runs:** a manual override from Settings → the nightly downloaded by *Update engine* (app-data) → the bundled one → bare `yt-dlp` on PATH (dev). ffmpeg, ffprobe and deno always come from the app bundle, wherever the yt-dlp binary itself came from.

**Where the bundle keeps the engine:**

| Bundle | Engine directory |
| --- | --- |
| AppImage | `<APPDIR>/usr/lib/<product name>/engine/` — discovered by the smoke check |
| `.deb` | `/usr/lib/<product name>/engine/` — read from the installed package |
| Windows installer | `<install dir>\engine\` (per-user install dir: `%LOCALAPPDATA%\Winch`) |
| macOS `.app` | `Contents/Resources/engine/` |

## Testing

All gates must be green at all times; fixes land as a RED→GREEN pass per unit:

```bash
cd src-tauri && cargo test            # Rust: 87 tests
npx vitest run                        # front-end: 36 tests
cd src-tauri && cargo clippy --all-targets   # no warnings
npx tsc --noEmit                      # types clean
bash scripts/check-brand.sh           # names/strings agree with brand/brand.json
```

CI runs these gates plus the three bundle pipelines — Linux, Windows and
macOS — on every push and every PR (`.github/workflows/ci.yml`). Each
pipeline builds the real installer and then smoke-checks it: the artifact
exists and is non-empty, and the engine binaries actually run from inside
the packaged layout. Every run publishes its step logs to the `ci-report`
branch, so results are readable without signing in.

## Releases

Releases are tag-driven: pushing a `vX.Y.Z` tag runs the same pipelines and
then publishes a GitHub Release from their artifacts
(`scripts/ci-release.sh`):

1. every pipeline must be green — a failed one means no release;
2. each artifact is verified (present, non-empty, expected type) and gets a
   `SHA256SUMS` file;
3. the release notes come from `.github/release-notes/vX.Y.Z.md`, with the
   pipeline links and the auto-generated commit log appended — the commit log
   is generated against the previous **published release** (`gh release
   list`), never against the previous tag (a tag can exist without a
   release, and diffing against it would empty the notes);
4. the artifacts are optionally copied to the S3 mirror, then the release
   manifest is built, published to the `releases` branch and attached to the
   release as `latest.json`.

To cut a release:

```bash
# 1. bump `version` in package.json, src-tauri/tauri.conf.json and
#    src-tauri/Cargo.toml (keep all three equal), sync both lockfiles
# 2. add .github/release-notes/vX.Y.Z.md
# 3. commit, wait for green pipelines on main, then:
git tag -a vX.Y.Z -m "..." && git push origin vX.Y.Z
```

Re-pushing a tag is safe: an existing release gets its notes and assets
refreshed instead of failing.

### The release manifest and the `releases` branch

Every publish also writes a versioned (schema 1) manifest that the
[landing](https://github.com/auxfix/winch-site) reads at build time:

- <https://raw.githubusercontent.com/auxfix/winch/releases/latest.json> —
  all releases, newest first;
- <https://raw.githubusercontent.com/auxfix/winch/releases.json> — the last
  20 releases, same document shape.

`scripts/release-manifest.mjs` builds it from the verified artifacts (name,
bytes and sha256 are read from the files / `SHA256SUMS`, never typed), the
published release metadata and the front matter of the notes: a YAML-ish
block between `---` lines at the top of `.github/release-notes/vX.Y.Z.md`
carrying `title`, `highlights` (list), `requirements` (`windows` / `macos` /
`linux`) and `screenshots` (list of `asset` + `alt`). GitHub never sees the
block — the release script strips it before publishing the notes. Merges are
idempotent: a re-run replaces only its own tag's entry. The rehearsal job
builds and validates the manifest from the real artifacts of every branch
push, long before the tag exists.

### The optional download mirror (any S3-compatible storage, e.g. Selectel)

Five lines to switch it on:

1. Create a public S3-compatible bucket (Selectel: Object Storage,
   optionally in front of their CDN).
2. Add repository secrets `MIRROR_S3_ENDPOINT` (e.g.
   `https://s3.ru-1.storage.selcloud.ru`), `MIRROR_S3_BUCKET`,
   `MIRROR_S3_ACCESS_KEY_ID`, `MIRROR_S3_SECRET_ACCESS_KEY` (Selectel:
   Object Storage → credentials) and `MIRROR_PUBLIC_BASE_URL` (the public
   bucket/CDN URL used for the answer checks).
3. Optional CDN cache purge: `MIRROR_CDN_AUTH_JSON` with
   `{"token":"<project IAM token>","endpoint":"https://api.selectel.ru","domain":"<cdn-domain>"}`.
4. Optional immediate landing update: `LANDING_DISPATCH_TOKEN` (a token for
   `auxfix/winch-site` allowed to send `repository_dispatch`); without it the
   landing's hourly schedule picks the release up anyway.
5. Cut a release. Every optional step skips with one log line when its
   secrets are absent; a mirror link enters the manifest only after its
   public URL answered. The mirror logic is **stub-verified**
   (`scripts/test-mirror.sh` in the frontend job) — no cloud account was
   available to test against.

### Code signing (optional)

The pipelines sign automatically when these repository secrets exist; without
them the builds are unsigned:

| Platform | Secrets |
| --- | --- |
| macOS | `APPLE_CERTIFICATE` (base64 `.p12`), `APPLE_CERTIFICATE_PASSWORD`, `APPLE_SIGNING_IDENTITY`; for notarization also `APPLE_ID`, `APPLE_PASSWORD`, `APPLE_TEAM_ID` |
| Windows | `WINDOWS_CERTIFICATE` (base64 PFX), `WINDOWS_CERTIFICATE_PASSWORD` |

## Licensing

- **Winch's own code: MIT** — see [`LICENSE`](LICENSE).
- The bundles ship third-party binaries: yt-dlp (Unlicense), ffmpeg/ffprobe
  (**GPL-3.0-or-later** — every bundled build is configured
  `--enable-gpl --enable-version3`), deno (MIT). Attribution, the GPL text
  and the source-availability offer live in
  [`THIRD-PARTY-LICENSES.md`](THIRD-PARTY-LICENSES.md) and `licenses/`.
- The Rust dependency tree (480 crates) is entirely permissive — no copyleft
  crates anywhere in it.

## Contributing

Contributions welcome — the app is small and opinionated on purpose, so a few ground rules:

1. **Read `PLAN.md` first.** It is the locked decisions list (engine delivery channel, cookie strategy, what's in vs deferred — e.g. no playlists/quality pickers in v1). Don't open PRs that re-litigate locked decisions; propose it as an issue first.
2. **Ship one slice per PR.** A fix/feature should carry its backend bit, its UI bit, and its tests together. Big multi-bucket PRs rot; keep it reviewable.
3. **Tests are RED→GREEN by habit.** Write the failing test first, then the fix. If you're deliberately changing a contract (e.g. the runner now feeding stderr to the parser), say so in the commit message.
4. **Don't regenerate engine assets.** `src-tauri/engine/` is filled by `scripts/fetch-engine.sh`; commit script changes, not re-fetched binaries — binaries are build-day inputs and live unpacked on the build machine.
5. **Commit style:** one-line summary, blank line, bullet body. Example: `fix(engine): --progress, ffmpeg-location, PATH for deno`.
6. **Cross-platform honesty:** changes to engine resolution, path handling, or arg building must be Windows-safe and macOS-safe (`cfg!(windows)` gates, `PathBuf` joins, no Unix-only shell assumptions). CI builds all three OSes; still call out what you couldn't test.
7. **Where the bugs live** ("my app doesn't do X" fixes): `src-tauri/src/downloader.rs` (arg builder/parser/runner), `src-tauri/src/lib.rs` (commands, events, engine resolution), `src/components/*.tsx` (the three tabs). The shell conventions (all tabs stay mounted; Settings refetches on open) are deliberate — see `src/App.tsx`.
8. **Agent instructions live in `AGENTS.md`**, with the full history and handoff in `CONTEXT.md` and one long-form file per work iteration in `docs/context/`.

## Filing issues

Please include:

- your OS and where you got the app (release artifact, or built from source at which commit);
- what you expected and what happened;
- for a failed download: the one-line error and the **Full engine output** block
  the app shows under it (check it for cookies or tokens before posting);
- for a startup problem: what the **Missing components** banner says, or the
  output of `yt-dlp --version` if you run the engine from the bundle manually.

## Project layout

```
src/                     React front end (DownloadTab, HistoryTab, SettingsTab)
src-tauri/src/           Rust commands, engine chain, yt-dlp plumbing
src-tauri/engine/        fetched binaries (build-day inputs, gitignored)
src-tauri/icons/         app icons, generated from src-tauri/app-icon.svg
src-tauri/installer/     Windows installer artwork (source + BMP)
scripts/fetch-engine.sh  engine set fetcher (run per build OS, checksum-verified)
scripts/ci-*.sh          CI helpers: step logging, bundle smoke checks, release,
                         brand gate, engine fetch
brand/                   brand.json (single source of truth), master logo, palette
tests/                   vitest suites
docs/context/            one long-form context file per work iteration
.github/workflows/       CI: gates + Linux/Windows/macOS pipelines + release
.github/release-notes/   per-tag hand-crafted release notes and screenshots
licenses/                bundled-license texts (GPL-3.0, deno MIT)
PLAN.md                  locked decisions / milestone ledger
AGENTS.md                operating rules for coding agents
CONTEXT.md               project history, handoff and work log
THIRD-PARTY-LICENSES.md  what ships, under which license, source offers
```
