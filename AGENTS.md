# AGENTS.md — operating rules for coding agents

**Winch**: Tauri v2 + React 19 + TypeScript desktop GUI around yt-dlp (mp3/video
downloader). Linux, Windows and macOS, all first-class. Full history & handoff:
[`CONTEXT.md`](CONTEXT.md); one long-form file per work iteration:
[`docs/context/`](docs/context/README.md) (rule 14). Locked product decisions:
[`PLAN.md`](PLAN.md).

## Commands — run the gates before claiming done

```bash
npx vitest run                          # frontend tests (jsdom)
npm run build                           # tsc + vite build (typecheck gate)
cd src-tauri && cargo test              # Rust unit tests (live beside the code)
cd src-tauri && cargo clippy --all-targets   # MUST stay warning-free
bash scripts/check-brand.sh             # brand gate (needs `git add` first: it greps tracked files)
```

All five are green in CI (`-D warnings` on clippy). A change that breaks any
gate is not done. **No `cargo fmt` gate — the codebase is intentionally not
rustfmt-formatted; do not reformat en masse.**

Engine binaries (needed to actually *run* the app, never to test) — one fetch
per build OS, every download checksum-verified:

```bash
bash scripts/fetch-engine.sh linux      # or: windows (Git-Bash) / macos
```

CI helpers (plain bash, run by the workflows):

```bash
bash scripts/ci-step.sh <name> <cmd>…   # run a step with a saved log + summary line
bash scripts/ci-smoke.sh linux|windows|macos   # verify a freshly built bundle
bash scripts/ci-release.sh              # publish the release for a v* tag
RELEASE_DRY_RUN=1 bash scripts/ci-release.sh   # rehearse: verify + assemble, publish nothing
```

ZCode's shell on the dev machine exports `ARGV0`, which breaks the Volta and
rustup shims (`node`, `npm`, `cargo`) and ImageMagick's `import`/`identify`:
start such commands with `unset ARGV0;`.

## Hard rules

1. **Never commit anything from `src-tauri/engine/`** — binaries are
   build-day inputs, gitignored. `engine/README.txt` is intentionally tracked
   (it keeps tauri-build's `engine/*` resource glob alive; deleting it breaks
   every fresh-clone `cargo test`/CI).
2. **Shell scripts that run in CI must not assume `/bin/sh` is bash.** On
   Ubuntu runners it's dash: no `pipefail`, no arrays. Use `bash` shebangs and
   explicit `bash script.sh` invocation. `scripts/fetch-engine.sh` also runs
   under macOS `/bin/bash` 3.2: no associative arrays, no `mapfile`, no
   `${x,,}`.
3. **Keep the UI shell conventions**: all tabs stay mounted (hidden via the
   `hidden` attribute) so in-flight download state survives tab switches;
   panels that show backend data refetch on an `active` prop (see
   `SettingsTab`/`HistoryTab`).
4. **Rust commands that can block must be `#[tauri::command(async)]`** — sync
   Tauri commands run on the main thread and freeze the UI. Never spawn a
   process or do unbounded I/O in a sync command.
5. **CSS performance is a feature here**: the app was once "super laggy"
   because of animated `filter: blur()` layers + `backdrop-filter` over
   animated backgrounds (WebKitGTK burns CPU on those). No animated blur, no
   perpetual infinite animations beyond the small spinner/indeterminate bar.
6. **Licensing guardrails**: bundled ffmpeg/ffprobe are **GPL-3.0-or-later**
   builds (`--enable-gpl --enable-version3`) run as separate processes; ffplay
   must stay excluded (the fetch script deletes a stale copy); deno is MIT; the
   app is MIT. Before changing `scripts/fetch-engine.sh`, `tauri.conf.json`
   `bundle.resources`, or dependencies — read `THIRD-PARTY-LICENSES.md` and
   update it (and the `licenses/` texts) in the same change. Never bundle a
   `--enable-nonfree` build — `scripts/ci-smoke.sh` runs `ffmpeg -L` on the
   bundled binary in every pipeline and fails the build otherwise.
7. **reqwest is built with `default-features = false` + `default-tls`.** If you
   touch its features, keep a TLS backend enabled or HTTPS silently dies at
   runtime (this exact bug shipped once — `update_engine` was dead on arrival).
8. Don't re-litigate PLAN.md's locked decisions (bundle strategy, cookie
   chain, queue-of-one, no cancel in v1, 1080p cap) without proposing it as an
   issue first; record an accepted change in PLAN.md's "Decision log".
9. **All three pipelines are the gate.** `ci.yml` runs the Linux, Windows and
   macOS bundle jobs on every push; nothing merges or ships with one red. A
   workflow or script change is only "done" once you have read its run's
   report — not because the YAML parsed.
10. **No binary without a checksum.** Every download in `scripts/fetch-engine.sh`
    is verified against the SHA-256 its upstream publishes next to it; a new
    source comes with its checksum file or it doesn't come.
11. **Engine and sibling tools are resolved separately.** yt-dlp may come from
    a manual override, the app-data nightly ("Update engine"), the bundle or
    PATH; ffmpeg/ffprobe/deno always come from the bundle (`engine::sibling_dir`).
    An updated or overridden yt-dlp never carries its own tools — don't make the
    engine's parent directory the tools' home again.
12. **Rust tests must pass on Windows and macOS.** Fixtures that need a POSIX
    shell live behind `#[cfg(unix)]` (see `runner_tests`); name engine
    binaries through `health::binary_name` (`.exe` on Windows); `cargo test`
    runs in all three pipelines.
13. **Line endings are LF everywhere** (`.gitattributes`); keep it that way or
    the Windows checkout breaks the shell scripts.
14. **A task is not done until its context is written.** After *every* task,
    in the same change or as the very next one:
    - update `CONTEXT.md` (snapshot, work log, quirks, known issues —
      whatever the task made true or false);
    - update this file when a rule, command or gotcha changed;
    - add `docs/context/NN_name_of_feature.context.md` — `NN` is the next free
      two-digit number — and list it in `docs/context/README.md`.
    The file is the explicit, self-contained account of the iteration for a
    reader who has no memory of the session: the request, what was built, why
    it is built that way, everything that went wrong and how it was found,
    the evidence (commit, PR and run links, test counts), how to work with
    the result, what is left open. Write down only what you verified, and
    name what you could not. `docs/context/02_…` is the example to follow.
15. **`brand/brand.json` is the single source of truth for the brand**: name
    (`Winch`), slug (`winch`), identifier (`com.auxfix.winch`), tagline,
    one-liner, links, attribution, disclaimer. `scripts/check-brand.sh` (runs
    in the `frontend` CI job) fails when `package.json`, `Cargo.toml`,
    `tauri.conf.json`, `index.html`, the shell strings in `src/strings.ts`,
    the release title in `scripts/ci-release.sh` or the README heading
    disagree with it, when `src-tauri/app-icon.svg` is not a byte-identical
    copy of `brand/logo.svg`, and on stray old-brand strings (the B-14
    allowlist: historical mentions in `CONTEXT.md`, `docs/context/`,
    `ASSIGNMENT-v0.1.0.md`, the published v0.0.1 notes, plus exactly one
    sanctioned line each in `src-tauri/src/migrate.rs` and `src/strings.ts`).
    Change brand strings through `brand.json` and its mirrors together.
16. **No synchronous Tauri command does I/O or starts a process — a test
    enforces it.** `src-tauri/src/async_gate.rs` reads the registered
    `generate_handler!` list (via `include_str!("lib.rs")`) and fails for
    any command that is not `async` unless it is in the short pure
    allowlist (`migration_status`, `cancel_metadata`). A new command that
    reads/writes files, touches the network or spawns a process must be
    `#[tauri::command(async)]` (or `async fn`); only provably pure commands
    may join the allowlist, each with a one-line proof.
17. **The CSP is real; remote images have exactly one door.**
    `tauri.conf.json` sets a strict CSP — `img-src 'self' data:`, no
    remote hosts, no arbitrary `connect-src`. Remote thumbnails (link
    preview, history) load only through the `fetch_thumbnail` command
    (`src-tauri/src/thumbnail.rs`: https + host allowlist + size cap →
    `data:` URL). A new thumbnail host goes into that allowlist, never
    into the CSP. The `script-src` sha256 hashes the pre-paint theme
    script inside `index.html` — change the two together or the app
    renders unthemed.

## Commit style

One-line summary, blank line, bullet body. Prefixes in use: `fix(...)`,
`perf(...)`, `feat(...)`, `ci(...)`, `chore(...)`, `docs`. Mention test counts
when they change. Tests are RED→GREEN by habit: failing test first, then the
fix.

## Architecture 30-second map

- `src/App.tsx` — shell (topbar, theme toggle, tabs, preflight banner, the
  quit dialog (Q-10), the Ctrl/Cmd+1/2/3 tab shortcuts);
  `src/components/{DownloadTab,HistoryTab,SettingsTab}.tsx` — the three
  panels; `src/components/queue/` — the queue list: memoized `JobRow`
  (one event snapshot re-renders one row, Q-13), `QueueList` (batch
  headers, recovery/folder banners), `useQueue` (events + commands; Rule A:
  a command response replays the events logged while it was in flight, so a
  stale snapshot never hides an instant hold, failure, pause or removal;
  Rule B: the queue-wide folder hold can arrive by event, and only a
  snapshot requested after that event may clear it);
  `src/components/preview/` — the link preview (M-1…M-9): exactly one
  `fetch_metadata` request in flight (a newer link cancels the older via
  `cancel_metadata` and stale answers are dropped by requestId), the last
  50 previews cached in a module-level Map for the session (never on
  disk), remote thumbnails only through `fetch_thumbnail` (rule 17);
  `src/components/{ConfirmDialog,Tooltip}.tsx` — shared prompt and tooltip.
- The strings lint (S-5) is a gate: `tests/strings-lint.test.tsx` fails
  when prose appears as a JSX text node or as a visible attribute
  (`aria-label`, `title`, `placeholder`, `alt`) in `src/App.tsx` or
  `src/components/**` — every user-visible word lives in `src/strings.ts`.
- Keyboard (U-6): Ctrl/Cmd+V pastes into the link field from anywhere in
  the Download tab outside a text field (and calls the preview hook),
  Enter in the field adds to the queue, Esc cancels a preview,
  Ctrl/Cmd+1/2/3 switch tabs, Space on a
  focused queue row pauses/resumes. Every icon button carries an
  accessible label AND a tooltip.
- `src-tauri/src/lib.rs` — commands, `DownloadEvent` enum (job-keyed:
  `QueueJob`/`QueueRemoved`/`JobLog`/`QueueRecovered`/`QuitRequested`,
  plus `AppLog` for store diagnostics, over the `download-event`
  channel), engine resolution (`resolved_engine`), kill-child-on-exit.
- `src-tauri/src/file_actions.rs` — open/reveal/copy-path for finished rows
  behind the `SystemBridge` trait (opener + clipboard plugins; a typed
  `NoHandler` outcome so the UI can offer Show in folder).
- `src-tauri/src/quit_guard.rs` — Q-10's pure `decide` (unfinished > 0 →
  ask, else quit) and the managed `QuitGuard` flag (default off); the
  close-request interception is in `lib.rs`'s run loop.
- `src-tauri/src/engine.rs` — which yt-dlp runs (override > app-data > bundle >
  PATH) and where its sibling tools live (`sibling_dir`).
- `src-tauri/src/downloader.rs` — argv builder, `--newline` parsers, subprocess
  runner (`run_engine_tracked` streams stdout+stderr line-by-line).
- `src-tauri/src/presets.rs` — the six output presets and the pure
  preset+options → yt-dlp argv function (resolution cap, re-encode rules,
  toggle capability, the F-9 phase classifier, F-3's MKV rescue helpers).
  **A new preset is one table row plus argv tests.**
- `src-tauri/src/filenames.rs` — the `{title}`-style template engine
  (N-1), the triple-OS sanitizer, collision-free targets (N-4), partial
  siblings (N-5), the folder probe (N-6) and the space math (N-7).
- `src-tauri/src/metadata.rs` — the metadata-only preview command (M-2):
  bounded `--dump-single-json`, 25 s timeout + per-request cancel, pure
  JSON parsing; `fetch_metadata`/`cancel_metadata` live in `lib.rs`.
- `src-tauri/src/queue/` — the persistent job queue (§6.5, Q-1…Q-13):
  `mod.rs` holds the `Job` model, the scheduler, and the whole lifecycle —
  queued → preparing → downloading → postprocessing → completed/failed
  (paused and cancelled are states too; illegal transitions are rejected,
  never guessed); `runner.rs` is the seam (`Runner` = real yt-dlp vs
  scripted fake, `Clock` = wall time vs a virtual clock), which is why
  every queue rule has a state-machine test without an engine or network.
  Persistence is app-data `queue.json` (unfinished jobs only), recovery
  maps running → paused and waiting → queued-but-held, and progress/state
  ride the `download-event` channel keyed by job id. **A new engine
  outcome gets a queue test: add a scripted `Step` case in
  `queue/tests.rs` — never the real engine.**
- `src/components/HistoryTab.tsx` + `src/components/history/` — the
  history tab (PR 9, H-4…H-11): memoized `HistoryRow` (keyed by entry id,
  stable `actions` object — one change re-renders one row),
  `Thumb` (cached thumbnails load only through `load_cached_thumbnail`,
  never a remote fetch — rule 17), `types.ts` (the entry mirror, legacy
  defaults, re-download options), `format.ts`. The tab refetches on the
  `active` prop (rule 3); `check_history_files` runs for the current
  page's ids only; deletion is trash-first with a second, file-naming
  permanent confirmation (`ConfirmDialog`'s optional `altLabel`/`onAlt`);
  removals are records-only and every one asks first. A new row field
  derives its default in `types.ts`, a new delete sentence joins
  `HISTORY_DELETE_ERRORS`, all prose lives in `src/strings.ts`.
- `src-tauri/src/thumbnail.rs` — the ONE allowlisted remote-image door
  (V-2): host allowlist → https fetch → `data:` URL for `fetch_thumbnail`; the fetch goes through the same
  proxy resolution as the platform's downloads — override, else global (X-1).
- `src-tauri/src/async_gate.rs` — the U-7 test: no sync Tauri command does
  I/O or starts a process (rule 16); pure allowlist lives there.
- `src-tauri/src/health.rs` — preflight incl. `--version` identity probe
  (a file that exists but isn't yt-dlp must fail).
- `src-tauri/src/{settings,history,updater}.rs` — atomic JSON stores and the
  nightly updater (`.part` → verify → rename).
- `src-tauri/src/history.rs` — the history store (PR 9): ONE JSON array,
  1,000-entry cap, oldest evicted first with its cached thumbnail under
  app-data `thumbnails/<id>` (filled at `load()` from one `read_dir`, so
  the tab works offline); 0.0.x entries load with a `legacy-<index>` id,
  the platform inferred by the offline classifier and derived
  status/times; records-only `remove`/`clear` (files are never touched by
  them); file deletion goes through the `TrashBridge` trait (`RealTrash`
  = the `trash` crate, MIT OR Apache-2.0) — trash mode, permanent only
  with `confirmed: true`, typed `DeleteFileError`s (`noTrash` when the
  platform has none). New history behaviour = a temp-dir test here.
- `src-tauri/src/platform.rs` — the platform profile table and the pure,
  offline link normalizer/classifier (`normalize` → `classify` → badge).
  **Adding a platform is one profile row plus its tests, nothing else.**
- `src-tauri/src/auth.rs` — per-platform cookie sources: the A-2
  resolution chain (`resolve`), cookies.txt validation (A-5), warnings,
  status chips, the `login_warning` hook (A-11) the preview/queue call.
- `src-tauri/src/proxy.rs` — proxy validation, credential masking
  (`user:•••@host`), override-before-global resolution (X-1…X-6).
- `src-tauri/src/errors.rs` — THE one error classifier
  (`classify(output, platform, phase)`): phrase tables → class + sentence
  + one action + retry flag. **Every new engine error gets a table row
  and a test; phrase tables live here and only here** (the old YouTube
  cookie detector was absorbed by it). The browser-cookie-store-missing
  family (`could not find … cookies database`) is `AuthRequired` — that
  class arms A-4's retry-once-without-cookies — but carries its own
  sentence and the `OpenSettings` action; it is matched before the
  io-shaped buckets and is also the preview's one fallback trigger.
- Every settings read goes through the ONE migration function
  (`settings::migrate`) — schema version in the file, 0.0.x format migrates
  forward, unknown keys preserved, invalid value → default + one notice.
  The defaults live in exactly one place (`Settings::default()`, asserted
  row by row by `s3_defaults_table`); don't grow defaults anywhere else.
- Frontend throttles progress (Rust ≥100 ms/≥1 % delta, JS coalesces bursts);
  don't remove those throttles — they exist because yt-dlp emits many lines/s.

**Bundle layout** (where the app looks for the engine):

| Bundle | Engine directory |
| --- | --- |
| AppImage | `<APPDIR>/usr/lib/<product name>/engine/` — discovered by the smoke check |
| `.deb` | `/usr/lib/<product name>/engine/` — read via `dpkg -L` |
| Windows NSIS | `<install dir>\engine\` (per-user install dir `%LOCALAPPDATA%\Winch`) |
| macOS `.app` | `Contents/Resources/engine/` |

Platform-specific bundle config lives in `tauri.linux/macos/windows.conf.json`
(Tauri merges them automatically); the macOS file sets ad-hoc signing
(`signingIdentity: "-"`) and `minimumSystemVersion`, the Windows file the
per-user install mode and the installer artwork in `src-tauri/installer/`.

## CI, observing runs, releasing

- One workflow, `.github/workflows/ci.yml`: gates (frontend, rust) + three
  bundle pipelines + `Release` (tag pushes only) + `CI report`.
- **One run per push.** There is no `pull_request` trigger on purpose — it
  ran everything twice for the same commit; a pull request shows the checks
  of its head's push run. `concurrency` is `ci-<event>-<ref>` with
  cancel-in-progress for branch pushes other than `main`: a superseded push
  frees its runners, tag runs and `main` are never cancelled.
- **Reading a run.** `gh` is installed and logged in on the dev machine:
  `gh run list`, `gh run view <id> --log-failed`, and `gh run rerun <id>
  --failed` for a job that runner capacity cancelled (macOS does that a lot
  — re-run it, do not change code). Without a login, step summaries are not
  public and the unauthenticated limit is 60 requests/hour; what is public:
  - `GET /repos/auxfix/winch/commits/<sha>/check-runs` — job conclusions;
  - `GET /repos/auxfix/winch/check-runs/<id>/annotations` — the one error
    line that matters ("Unrecognized named-value: 'job'", "exit code 101");
  - the `ci-report` branch — full step logs. Every job writes them through
    `scripts/ci-step.sh` and the `CI report` job pushes them there: read a
    run with `git fetch origin ci-report && git show FETCH_HEAD:ci-report/index.md`
    (root = newest run, `ci-report/history/<run-id>/` = the previous 30).
- **A run named after the workflow file** (`.github/workflows/ci.yml` instead
  of `CI`) never parsed: no jobs, no check runs, no report. Check the two
  things that caused it here: a workflow-level `env:` only knows the
  `github`/`secrets`/`inputs`/`vars` contexts (not `runner.temp`), and an
  action's input `description` is evaluated too (`${{ job.status }}` there
  invalidates the manifest and every job fails while loading it).
- **Pull requests.** Open one per branch as soon as the branch is pushed
  (`gh pr create --title "<commit subject>" --body-file <commit message>`):
  the description is the branch's commit message(s) plus the CI evidence.
  The Actions token is not allowed to open PRs, so this needs the `gh`
  login; without one, say so instead of calling the branch a PR. Merge by
  fast-forwarding `main` over SSH once every pipeline is green on the
  branch's own head (`git push origin <branch>:main`) — GitHub shows the PR
  as merged, and history stays linear.
- Releases are tag-driven (`v*`): the same pipelines build, then
  `scripts/ci-release.sh` verifies every artifact, writes `SHA256SUMS`,
  assembles `.github/release-notes/vX.Y.Z.md` (+ pipeline links + commit log)
  and publishes. The notes file is **required** and must contain a line
  `<!-- pipelines -->` (where the pipeline links go); screenshots live next to
  it in `.github/release-notes/vX.Y.Z/` and are uploaded as release assets.
  Bump the version in `package.json`, `src-tauri/tauri.conf.json`,
  `src-tauri/Cargo.toml` (+ both lockfiles), then push the tag once main is
  green. Re-pushing a tag is safe (release is edited in place).
  **The `Release rehearsal` job runs the same download and
  `scripts/ci-release.sh` with `RELEASE_DRY_RUN=1` on every branch push**
  (verify, `SHA256SUMS`, notes, manifest build + validation — publishes
  nothing), so a broken release path shows up on a pull request, not at the
  tag. Push a tag only with a green rehearsal on that exact commit.
  (`v0.0.2` is tagged and unreleased: its tag run, 48856471538, predates the
  fix.)
- **The manifest and its order.** After the publish, `ci-release.sh` runs:
  optional mirror upload → manifest build (`scripts/release-manifest.mjs`,
  schema 1; bytes/sha256/URLs read from the artifacts and the notes' front
  matter, never typed) → publish to the `releases` branch (`latest.json`,
  `releases.json`, `releases/<tag>/release.json`, throwaway-index force push)
  → `latest.json` attached to the release → optional CDN purge → optional
  `repository_dispatch` to `auxfix/winch-site`. The mirror MUST run before
  the manifest build: a mirror link enters the manifest only when its public
  URL answered. The merge is idempotent by tag (it replaces only its own
  entry, and reads the previous `latest.json` from the `releases` branch).
  Every optional step needs its secrets mapped into the job `env` (`secrets`
  is not available in `if:`) and skips with ONE log line when absent;
  `scripts/test-mirror.sh` stub-verifies both mirror scripts in the
  `frontend` job (never create cloud resources; say "stub-verified").
- **The commit log comes from `gh release list`, not `git tag`.** A tag can
  exist without a release (`v0.0.2` was superseded); diffing the notes
  against such a tag empties them. The notes may carry YAML-ish front matter
  (between `---` lines: `title`, `highlights`, `requirements`, `screenshots`)
  for the manifest — the script strips it, GitHub never sees it.
- Code signing is opt-in by secrets: `APPLE_CERTIFICATE`/`APPLE_CERTIFICATE_PASSWORD`/
  `APPLE_SIGNING_IDENTITY` (+ `APPLE_ID`/`APPLE_PASSWORD`/`APPLE_TEAM_ID` to
  notarize) and `WINDOWS_CERTIFICATE`/`WINDOWS_CERTIFICATE_PASSWORD`. Without
  them the builds are unsigned (ad-hoc on macOS).

## Gotchas that have already bitten this repo

- tauri-build validates resource globs **at compile time** (empty `engine/` =
  failed build script).
- GitHub ubuntu-22.04 runners have **no `nasm`** (aws-lc-sys needs it; all
  Linux jobs install it — keep that). The macOS job installs it too: the
  x86_64 slice of the universal build needs it.
- `ubuntu-22.04` is pinned for the Linux bundle on purpose: it is the oldest
  supported image, so the AppImage/`.deb` keep the widest glibc reach.
- A universal macOS build is `tauri build --target universal-apple-darwin`
  with both Apple targets installed; its artifacts land under
  `target/universal-apple-darwin/`.
- yt-dlp's FFmpeg-Builds publishes **no macOS binaries**. macOS takes
  ffmpeg/ffprobe from ffmpeg.martin-riedl.de (release channel) and joins the
  two slices with `lipo`; the checksum sits next to the *final* download URL,
  not next to the `redirect/latest` URL. Upstream stops Intel release builds
  in January 2027 — find a new source before then.
- `eugeneware/ffmpeg-static` macOS builds are `--enable-nonfree` — never a
  candidate.
- ffmpeg.martin-riedl.de answers **HEAD requests 404 about half the time**
  and 404s a burst of requests: resolve its redirect with a plain GET
  (`-w '%{redirect_url}'`, no `-L`) and fetch with `--retry-all-errors`.
- ffmpeg and ffprobe take **`-version`**, not `--version` (yt-dlp and deno
  take `--version`); `<ffmpeg> --version | head -1` kills them with SIGPIPE
  under `pipefail`. Capture first, trim after.
- `windows-latest` carries **Visual Studio 18**: cmake-rs 0.1.54 panics
  inside the aws-lc-sys build script ("doesn't know how to generate cmake
  files for it"). The lockfile is on 0.1.58 — don't let it drift back.
- The repo's `.gitignore` has **`*.log`**: a plain `git add` of a directory of
  step logs adds nothing. The CI report publish uses `git add -f`.
- **`actions/upload-artifact` skips dotfiles by default**: the job status
  lives in `.status`, so that upload needs `include-hidden-files: true`.
- **`actions/upload-artifact` with several paths nests them** under their
  least common ancestor: the Linux job's two bundle paths made `dist-linux`
  hold `appimage/…` and `deb/…`, and the first real tag run (48856471538)
  found no `*.AppImage` at the top of `dist/`. The Linux job now uploads one
  flat staging directory, `ci-release.sh` flattens whatever it finds, and
  the **Release rehearsal** job exercises the real download → script path
  on every branch push (`RELEASE_DRY_RUN=1`).
- **`vtool -show-build` prints a `version` line in every load-command block**
  — inside `LC_BUILD_VERSION` it is the *linker's* version ("LD 1267.x"),
  not the deployment target. Only `minos` and the `version` of
  `LC_VERSION_MIN_MACOSX` are; the smoke check reads them block by block.
- The macOS ffmpeg and deno builds declare a **12.0 deployment target**, so
  `minimumSystemVersion` is 12.0 and the smoke check fails if any bundled
  binary needs a newer macOS than the bundle claims. Raise both together.
- A GitHub Actions **job summary is invisible without a token** (see above);
  don't rely on it for anything you need to read yourself.
- GitHub Actions **logs need repo admin via API**; step statuses/annotations
  are public.
- **macOS arm64 runners are scarce.** Around 17:00 UTC only one of three
  attempts got a runner; the rest were cancelled after eight minutes of
  queueing ("not acquired by Runner of type hosted"). A cancelled attempt is
  not a code failure. `macos-requeue.yml` re-runs it by itself after every
  CI run (`scripts/macos-requeue.sh`: only when the macOS job is the sole
  non-green job, the run is for the branch tip or a tag, and fewer than
  three attempts were made). If it did not, re-run in place with
  `gh run rerun <id> --failed`. Never cancel a queued run whose commit is
  still the branch tip — the re-queue would start it again.
  Do not push throwaway branches at the commit: every pushed branch runs
  the whole workflow again, twice if a pull request is open for it (`push`
  and `pull_request`), which competes for the same scarce runners. A macOS
  iteration is 25–30 minutes wall clock; validate on Linux first
  (`llvm-lipo`, `llvm-objdump --macho`, a stubbed `gh` for the release
  script).
- **The settings file's keys are the Rust field names** (`save_path`,
  `filename_template`, `proxy_overrides`); only `schemaVersion` is renamed.
  A hand-written profile with camelCase keys is silently read with defaults —
  a live run was sent down the wrong path this way.
- **Drive the built app for real before every release.** Linux AppImage on
  Xvfb with `GDK_BACKEND=x11` and `WAYLAND_DISPLAY` unset (otherwise the
  window opens on the real desktop), an isolated `XDG_CONFIG_HOME` /
  `XDG_DATA_HOME` / `HOME`, XTEST input, then read the file from disk and the
  app's `history.json`. Iteration 17 found five defects that neither suite
  could see (`docs/context/17_live_run_fixes.context.md`); the row-by-row
  record lives in `docs/verification.md`.

