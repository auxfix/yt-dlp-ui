# 16 — The history store: capacity, cached thumbnails, safe deletion (PR 9, Rust + UI halves, `feat/history`)

| | |
| --- | --- |
| Assignment | §6.9 H-1…H-12 (Rust half + UI half, both below), §6.11 L-1…L-5 (the file actions the UI calls), §12, §13.1 |
| Branch | `feat/history`, created from `feat/download-ui` @ `7b40756`, one commit (this half) |
| Result | `src-tauri/src/history.rs` rewritten (entry model, 1,000-entry cap with eviction, thumbnail cache, records-only remove/clear, batched file check, `TrashBridge` + typed deletion errors); `src-tauri/src/thumbnail.rs` gained `fetch_bytes` (`fetch` is a thin data:-URL wrapper over it — same https + allowlist + size-cap checks); `src-tauri/src/queue/{mod,tests}.rs` carry channel/duration/thumbnail from the metadata pass to the entry; `src-tauri/src/lib.rs` wires the cache dir, spawns the fire-and-forget cache and registers four new async commands; `Cargo.toml` adds `trash = "5"` |
| Gates | Rust half: cargo 243 → **253**, clippy `-D warnings` green. UI half: cargo 253 → **257** (the thumbnail reader), vitest 123 → **145**, `npm run build` green; `check-brand.sh` re-run over the whole branch. CI evidence: not pushed at the time of writing — the branch's own run is the evidence for both halves |

## Request

The Rust half of PR 9 of the v0.1.0 assignment: turn the 0.0.x-era history
JSON (200 entries, url/title/mode/ok/ts) into the §6.9 store — the full H-2
entry model, the H-3 capacity with eviction, the locally cached thumbnail
(H-2 "so the tab works offline"), the H-6 batched file check, the H-7/H-9
records-only removal rules, the H-8 trash/permanent deletion with its typed
errors, while H-1 stays true (only completed/failed jobs write) and H-10
holds (0.0.x entries load with derived defaults, platform inferred from the
link). No UI — that is the next step on this branch.

## What was built (this half)

- **Entry model (H-2, H-10).** `HistoryEntry` gained: `id`, `platform`
  ("youtube" | "instagram" | "vk" | "rutube" | "other"), `channel`,
  `durationSecs`, `thumbnailUrl`, `thumbPath`, `quality`
  ("1080p"…/"best"), `container` (the real file extension),
  `fileSize`, `status` ("completed" | "failed"), `startedAtMs`,
  `finishedAtMs` — beside the existing url/title/mode/ok/ts/error/
  preset/selector/batch fields. The file stays ONE JSON array;
  everything is `#[serde(default)]`, so a 0.0.x-shaped entry loads with
  defaults and `load()` derives the rest: a stable `legacy-<index>` id
  (so commands can address old entries), the platform via the pure
  `infer_platform` (the existing offline classifier in `platform.rs`;
  unclassifiable links → "other"), the status from `ok`, both times from
  the legacy `ts`. Nothing is rewritten on load.
- **Queue wiring (H-1, H-2).** `queue::Meta` and `Job` carry `channel`,
  `duration_secs` and `thumbnail`/`thumbnail_url` from the metadata pass
  (`#[serde(default)]` on the Job fields keeps older `queue.json` files
  loadable); `history_entry_for` fills the new fields — start time is the
  job's creation ms, finish time is the write moment, quality recomputed
  from the options (0 = best), size from the engine's reported total.
  H-1 was already structural (only `finalize_completion` and
  `finalize_failure` call `write_history`); `cancelled_jobs_never_write_
  history` existed, `paused_jobs_never_write_history` was added.
- **Capacity + thumbnail cache (H-3, H-2).** `HISTORY_MAX` 200 → 1000;
  append splits off everything past 1,000 (oldest first — entries are
  newest-first) and deletes each evicted entry's `thumbnails/<id>` file.
  A completed job's thumbnail is cached by `write_history` in lib.rs:
  fire-and-forget `tauri::async_runtime::spawn` → `history::cache_
  thumbnail` → `thumbnail::fetch_bytes` (THE allowlisted door) → atomic
  `.part` → rename under app-data `thumbnails/`. A failure of any of
  that is ignored and can never fail the job. `load()` fills `thumbPath`
  when the cache file exists (one `read_dir`), which is how the tab stays
  functional offline without the store rewriting history.json. Ids are
  sanitized before they become paths (`thumb_path` refuses "", ".", "..",
  `/`, `\`, NUL).
- **Commands (H-6…H-9), all `#[tauri::command(async)]`:**
  `check_history_files(ids)` → `[{ id, exists }]` in input order
  (H-6); `remove_history_entries(ids)` → removed count — records only,
  files and cached thumbnails untouched (H-7/H-9); `clear_history()` →
  removed count — records only (H-9); `delete_history_file(id, mode,
  confirmed)` (H-8): `mode: "trash"` moves the file to the system trash,
  `mode: "permanent"` is refused with `confirmationRequired` unless
  `confirmed: true`, and only after the file is gone is the entry
  removed. Typed errors (`DeleteFileError`, serde `tag = "error"`):
  `entryNotFound`, `noFile`, `fileMissing`, `noTrash`,
  `confirmationRequired`, `deleteFailed` — each carries the `path`/name
  for the confirmation dialog. The system calls sit behind the
  `TrashBridge` trait; production `RealTrash` is the `trash` crate
  (Windows Recycle Bin, macOS Trash, freedesktop trash — so `has_trash`
  is true on every first-class platform), tests drive a `FakeTrash`
  including the no-trash platform that answers `noTrash`.
- **Licensing:** `trash` v5, MIT OR Apache-2.0, recorded in
  `THIRD-PARTY-LICENSES.md` (rule 6).

## What went wrong / how it was found

- The first compile had three failures: `response.bytes()` yields
  `Bytes`, not `Vec<u8>` (needed `.to_vec()`); `history_entry_for`
  borrowed `file_path` after moving it into the struct literal
  (compute `container` first); and the rewritten history.rs kept the
  fully-qualified `serde::Serialize` derives while also importing the
  names (unused import).
- Two of my own new tests were wrong, not the code: `put_file(.., "..")`
  cannot create a file named `..` (it resolves to the parent directory —
  IsADirectory), and the "entry without a file" case reused the helper
  that sets a default `file_path`, so it hit `fileMissing` instead of
  `noFile`.
- Clippy `-D warnings` rejected five collapsible `if`s; let-chains
  (`&& let Some(x) = …`) are used instead — fine on edition 2024.
- The old `fetch` returned the response's real `content_type` in the
  data: URL; the first refactor stubbed it to `image/*` — caught before
  compiling and fixed by returning `(content_type, bytes)` from
  `fetch_bytes` so the webview keeps getting `image/jpeg` etc.

## Evidence

- `cargo test`: 243 (base `7b40756`, measured via `git stash`) → **253**
  passed, 0 failed; the 10 new: legacy defaults + inference (YouTube, VK,
  non-link), eviction at 1,000 (oldest gone, its thumb gone, survivor's
  stays), batched existence (present/missing/no-path/unknown id),
  removal keeps files (+ unknown id no-op), clear keeps files, thumbPath
  fill + hostile ids, trash behind the fake, permanent with
  confirmation, permanent refused without it, no-trash typed error,
  deletion negative matrix, plus the queue's paused-writes-nothing test
  and the kept PR-3 store tests.
- `cargo clippy --all-targets -- -D warnings`: green.
- PR 6's CI bullet (run for its head `7b40756`):
  [run 48968388517](https://github.com/auxfix/winch/actions/runs/48968388517).
- Not verified here (honest gaps): the real trash move on Windows/macOS
  (the crate's own test suite covers the platforms; this repo's CI
  bundles don't run desktop-trash tests), and the offline rendering of
  `thumbPath` in the webview — that needs the asset protocol decision of
  the UI half.

## How to work with this

- The UI consumes `get_history` entries (camelCase; `platform`, `status`,
  `thumbPath`, `fileSize`, `container`, `quality`, `startedAtMs`,
  `finishedAtMs` now always filled after load) and the four commands
  above; `check_history_files` should be re-issued on tab activation and
  after any file action (H-6).
- A new history behaviour gets a table-driven test in
  `src/history.rs` next to the others — temp dirs only, never the real
  app-data; a new engine outcome still belongs to `queue/tests.rs`.
- Eviction and the cache assume `HistoryStore::with_thumbs_dir` is wired
  in lib.rs setup; a store without it simply never deletes or reports
  thumbnails.

## The UI half (second half of the branch)

### Request

The UI half of PR 9: build the history tab on top of the store — H-4 rows
(thumbnail, badge, quality line, size, time, status, error sentence), H-5
search/filters/sorts with removable chips, H-6 missing-file marks, H-7 the
action set, H-8 the trash-first delete flow with the second permanent
confirmation, H-9 the bulk removals, H-11 the 50-per-page list — plus the
one backend command the CSP forces: the webview can load neither local
files nor remote hosts, so even the locally cached thumbnail needs a
`data:` URL delivered by a command (`load_cached_thumbnail`).

### What was built (UI half)

- `src/components/HistoryTab.tsx` — the tab: fetch on the `active` prop
  (rule 3), search/filter/sort state, the 50-per-page slice, the
  `check_history_files` effect (page ids only), selection, the pending
  confirmation state and the notice line.
- `src/components/history/HistoryRow.tsx` — the memoized row (Q-13
  pattern: keyed by entry id, stable `actions` object built from
  `useCallback`s, so one check/selection change re-renders only its
  rows). Carries the checkbox, status dot, `icon-<mode>` testid kept from
  the old tab, the failure sentence and the engine-output expander, and
  the actions column (Open, the ⋯ menu with Show in folder, Copy link,
  Copy file path, Download again/Re-download, Remove from history,
  Delete file and remove). Missing rows lose Open and gain Re-download.
- `src/components/history/Thumb.tsx` — the cached-copy loader: one
  `load_cached_thumbnail` invoke per entry per session (a module-level
  Map), placeholder on any miss; `thumbPath`'s presence is the only
  trigger, so old rows never fetch remotely (rule 17).
- `src/components/history/types.ts` — the camelCase `HistoryEntry`
  mirror (every new field optional for 0.0.x entries), `statusOf` /
  `whenOf` (status and time derived from `ok`/`ts` on legacy entries),
  `downloadOptionsFor` (stored preset label → preset id, quality
  "1080p" → resolution cap, legacy audio/video fallback) and
  `fileNameOf` (the name the second delete dialog shows).
- `src/components/history/format.ts` — relative time ("12 min ago",
  yesterday, then `Intl` absolute) and `mm:ss`/`h:mm:ss` durations.
- `src/components/ConfirmDialog.tsx` — one optional second choice
  (`altLabel`/`onAlt`) rendered between confirm and cancel; the delete
  dialog uses it for "Delete permanently…" (this is the only shared
  component change; existing call sites are untouched).
- `load_cached_thumbnail` (Rust): `history::load_thumb_data_url` reads
  `thumbnails/<id>` — the path resolved ONLY from the id via the same
  `thumb_path` sanitizer (separator/`..`/NUL ids refused), capped at the
  fetch cap (`thumbnail::MAX_BYTES`), no network; `thumbnail.rs` grew
  `image_mime` (magic-byte sniff — the cache stores raw bytes with no
  extension) and `data_url`; the command wraps the read in
  `spawn_blocking`.
- Strings: `HISTORY`, `HISTORY_CONFIRM`, `HISTORY_DELETE_ERRORS`,
  `TIME_REL` in `src/strings.ts` (S-5); CSS additions under the history
  block of `src/App.css` (toolbar, chips, richer rows, bulk bar,
  notice — no animations, rule 5).

### Why built that way

- The delete flow mirrors H-8's two-step: the first dialog's primary
  button is the SAFE choice (Move to trash); "Delete permanently…" only
  switches to a second dialog that names the file, and that dialog's
  confirm is the only path that passes `confirmed: true` — the backend
  refuses anything else with `confirmationRequired`, which the UI turns
  into a sentence (never a silent delete).
- Bulk texts ("Only the records go — the files stay on disk") say what
  the backend guarantees (H-9): removals are records-only by design.
- The file check rides the page composition (a `pageKey` effect) rather
  than a per-action call: activation, refetches after removals/deletes
  and Show more all change it, so every visible row is re-checked with
  exactly one batched request — and never rows that are not on screen.
- Copy link goes through the clipboard plugin's `write_text` invoke
  directly (the capability `clipboard-manager:allow-write-text` is
  already granted; the JS package is not a dependency) — no new backend
  command, no `navigator.clipboard` uncertainty.
- `downloadOptionsFor` re-uses the queue's `add_to_queue` shape: the
  stored preset label maps back through `PRESET_OPTIONS` (F-8 stored it
  verbatim for exactly this), and only video presets carry the
  resolution cap derived from the recorded quality.

### What went wrong / how it was found (UI half)

- The first render failed an existing test ("failure row keeps URL
  context"): my fallback error sentence for 0.0.x failed rows duplicated
  the URL (title and sentence both showed `https://youtu.be/b`), and
  `getByText` saw two elements. Fixed by rendering the sentence only
  when `errorMessage` exists — legacy rows keep the URL in the title
  alone, like the old tab.
- `Thumb`'s session cache happily cached `[]` — the mock answered a
  non-string for a missing handler — because `if (data)` is truthy for
  arrays. Now only non-empty strings enter the cache; found because the
  thumbnail test's `load_cached_thumbnail` assert failed after an
  earlier test had "cached" the same id.
- The byte-size assertion said "41 MB" while `formatBytes` is 1024-based
  (41,000,000 bytes = 39.1 MB); the test now uses 41,943,040 bytes.
- The default sort is by date and the test entries carry different
  `ts` values, so selecting rows by page index picked different ids than
  the assertions assumed (a `toHaveBeenCalledWith` diff showed
  `job-2/job-3`). Tests now select rows by content.
- "Clear history" broke once because the bulk button and the dialog
  confirm share the label; dialog clicks are scoped to
  `screen.getByRole("alertdialog")`.

### Evidence (UI half)

- vitest: 123 → **145** passed, 0 failed (22 new tests listed in the
  Gates row; `tests/history-tab.test.tsx` grew from 4 to 26).
- cargo test: history module 15 → **19** (`load_thumb_data_url`: real
  PNG → `data:image/png;base64,…`, unknown id → `not_cached`,
  `../x` / `a/b` / `a\b` → `bad_thumbnail_id`, oversized → `too_large`).
- `npm run build` (tsc + vite) green.
- Not pushed at the time of writing; no CI links are cited for this
  half yet — the branch's own run will be the evidence for both halves
  (the main agent adds screenshots after this work).

### How to work with this (UI half)

- A new row field renders through `HistoryRow`; derive defaults in
  `types.ts` (`statusOf`/`whenOf`), never inside the JSX.
- A new filter or sort is a state key + a `filtered` clause + a chip
  entry + its test; the chips are the only filter UI.
- A new delete outcome: add the key to `HISTORY_DELETE_ERRORS` and, if
  it changes a row's state, handle it in `doDelete`'s catch.
- The session thumbnail cache is per-webview-session; a refreshed cache
  file shows up on the next app start (acceptable for a history tab).

### What is left open

- No virtualized list: 1,000 memoized rows across 20 pages are fine, but
  if the cap grows, a windowing pass is the first thing to add.
- The relative-time strings are English-only by design (the app is);
  `Intl.DateTimeFormat` handles the absolute ones locale-aware.
- `Copy link` reports nothing on failure (the plugin invoke is caught);
  if that ever matters, a copied-state chip is the cheap fix.
- The engine-output expander shows the stored 2,000-char tail; no
  "copy engine log" action yet.

## Evidence added after the merge

- Pull request [#36](https://github.com/auxfix/winch/pull/36), merged as
  `2cdf70c`; CI [run 48973848976](https://github.com/auxfix/winch/actions/runs/48973848976)
  green on Frontend, Rust, the three bundles and the Release rehearsal
  (attempt 2 — see below).
- Screenshots, both themes, taken from the built AppImage after two real
  downloads (a Rutube and a YouTube video): `docs/context/shots/16-history-*.png`
  here, and `.github/release-notes/v0.1.0/history.png` for the release notes.
- Two macOS flakes on the way, both fixed in the same PR or its successor:
  a history test read the "file missing" mark synchronously while
  `check_history_files` was still answering (now awaited, `2cdf70c`), and a
  2-second real-time bound in the queue test harness
  ([17](17_live_run_fixes.context.md)).
- **The live run corrected two things in this iteration** (PR
  [#37](https://github.com/auxfix/winch/pull/37)): the entry's `fileSize`
  was the streamed total, not the finished file (a 10 MB mp3 recorded as
  400 MB), and the thumbnail fetch ignored the proxy setting, so a YouTube
  thumbnail never cached on a network that needs one.

