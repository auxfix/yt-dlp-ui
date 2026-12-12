# 17 — The live run before the tag, and the five defects it found

| | |
| --- | --- |
| Iteration | 17 |
| Branch | `fix/live-run` (stacked on `feat/history`, merged after it) |
| Pull request | [#37](https://github.com/auxfix/winch/pull/37), merged as `995d931`; CI [run 48977492438](https://github.com/auxfix/winch/actions/runs/48977492438) (and [48976264670](https://github.com/auxfix/winch/actions/runs/48976264670) for the first push) |
| Requirements | not in the assignment's PR list — found by exercising §6 against real sites before pushing the tag; the record is `docs/verification.md` |
| Tests | vitest 145 → 153, cargo 257 → 270 |

## Outcome (read this first)

Two automated suites were green (145 + 257 tests) and the first real click
through the built app failed on the first link. Five defects followed, each
one invisible to the scripted fakes because each lived exactly where the
fakes stop: a browser that is not installed, the order in which a command
response and an event reach the window, the file that is left on disk, and a
network that needs a proxy. All five are fixed and each fix was re-run
through the rebuilt app; the last build completed a Rutube and a YouTube
download with correct titles, file sizes and cached thumbnails.

## The run

Linux AppImage on Xvfb `:98` (`GDK_BACKEND=x11`, `WAYLAND_DISPLAY` unset so
the window never lands on the real desktop), an isolated profile under
`XDG_CONFIG_HOME`/`XDG_DATA_HOME`/`HOME`, default settings except the proxy
this network needs for YouTube. Input through XTEST, the result read from
the file on disk, `ffprobe`, and the app's own `history.json`.

## The five defects

1. **A missing browser cookie store failed everything.** Default settings
   mean "cookies from the browser". With no Chrome profile the engine stops
   with `could not find chrome cookies database`; the phrase was classified
   `Unknown`, so neither the preview nor the queue fell back. Now the family
   is `AuthRequired` with its own sentence, and three call sites retry once
   without the browser flag: the preview, the download, and — found only
   after the first two were fixed — the job's own metadata probe (without
   it, files were named after the URL and no thumbnail was cached).
2. **A stale command snapshot masked instant verdicts.** `add_to_queue`
   answers with a snapshot taken right after dispatch; the worker's "held"
   event is emitted microseconds later and reached JS first; the response
   then overwrote it. The row said "Starting…" for minutes. Now a response
   is never applied over the events logged while its command was in flight,
   and the queue-wide folder hold arrives by event.
3. **A finished row said "Downloading"** — the row preferred the last engine
   phase over the state.
4. **A recovered waiting row offered Pause, not Resume**, although its prose
   said "will stay paused until you resume it".
5. **History stored the wrong size and thumbnails ignored the proxy.** The
   streamed total (400 MB for a 10 MB mp3) stood in for the file's size; and
   `i.ytimg.com` — reachable here only through the proxy — was always
   contacted directly.

A sixth, small one: Rutube's preview images come from `pic.rtbcdn.ru`, which
was not on the thumbnail allowlist.

## What went wrong / how it was found

- The first run was sent the wrong way by the test profile itself: the
   settings file's keys are the Rust field names (`save_path`), and a
   camelCase key is silently ignored, so the app fell back to a Downloads
   folder that did not exist. That mistake is what exposed defect 2 — the
  job was correctly held and the window said nothing. Recorded in `AGENTS.md`.
- Defect 1 was fixed twice: the third call site only showed once the first
  two worked and a download completed with a URL for a title.
- Two tests failed only on the macOS runner: a synchronous read of an
  asynchronously arriving mark (awaited), and a 2-second real-time bound in
  the queue harness (raised to 10 s — a bound, not an assertion; a passing
  case still returns as soon as its predicate holds).
- The first "light theme" screenshots were dark: the header button did not
  switch the theme under XTEST. The theme was set in the settings file
  instead, one launch per theme.

## Evidence

- `docs/verification.md` — every live row (host, link kind, preset, result,
  engine version, date) and what could not be verified.
- `tests/queue-order.test.tsx` (5), three queue-UI tests, one queue test for
  the file size, three metadata tests, nine for the cookie-store family,
  three for the thumbnail proxy table; the `lib.rs` wiring of the metadata
  fallback is verified by the live run only.
- Screenshots after the fixes: `docs/context/shots/16-*-{dark,light}.png`,
  `.github/release-notes/v0.1.0/`.

## How to work with the result

Before any release, drive the built app once with default settings and a
profile that has no browser installed: paste a public link, add it, read the
file from disk and compare it with the History row. Do it on both a direct
and a proxied network if one is available.

## Left open

- Queue rows do not show thumbnails yet (`renderThumbnail` hook is wired,
  unused); history and the preview do.
- When the metadata probe fails, the fallback file name is the sanitized
  link — correct but ugly; letting the engine name the file would need the
  collision and space checks to work without a known title.
- The video presets were not exercised through the window (see
  `docs/verification.md`).
