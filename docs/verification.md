# Verification against real sites

Rules marked 🌐 in `ASSIGNMENT-v0.1.0.md` §6 need real sites. Everything that
can be exercised without the network has an automated test (Rust for the
logic, vitest for the UI). This file records what was really run, with which
engine, and what came out — and, as plainly, what could **not** be verified
from the build network. No personal data: every link below is a public page.

| | |
| --- | --- |
| Engine | yt-dlp nightly `2026.12.10.232943` (the bundled one); ffmpeg/ffprobe and deno from the same bundle |
| Date | 2026-12-12 |
| Network | `rutube.ru` answers directly. YouTube and Instagram are unreachable directly from this machine and were reached **only** through a proxy that was already running (`socks5h://127.0.0.1:10808`, entered as the app's proxy setting). Nothing was installed, reconfigured or paid for. |
| Method | (1) read-only probes with the bundled engine (`--dump-single-json`, `--simulate`); (2) **real downloads through the built Linux AppImage** on Xvfb with an isolated profile and default settings (cookie source = the browser, no browser installed), one job per row; the result was read from the file on disk, from `ffprobe`, and from the app's own `history.json` |

## 1. End-to-end through the built app

Build: the Linux AppImage of commit `995d931` and its predecessors on the
same branch (`98d24e4`, `51eb220`). Rows marked "found a defect" were run on
the earlier build and are the origin of PR #37.

| Host | Kind of link | Preset | Result | Engine | Date |
| --- | --- | --- | --- | --- | --- |
| rutube.ru | public video, 0:49 | Audio · MP3 | **works** — `…/Rutube/<title>.mp3`, 644 KB, `ffprobe`: mp3, 49.4 s | 2026.12.10.232943 | 2026-12-12 |
| rutube.ru | public video, 11:05 | Audio · MP3 | **works** — 10,491,012 bytes, `ffprobe`: mp3, 664.7 s; history: title, channel, duration 665, platform `rutube`, file size 10491012, thumbnail cached | 2026.12.10.232943 | 2026-12-12 |
| youtube.com | public video ("Me at the zoo"), 0:19, anonymous, **through the proxy** | Audio · MP3 | **works** — `…/YouTube/Me at the zoo.mp3`, 121,715 bytes, `ffprobe`: mp3, 19.0 s; history: title, duration 19, file size 121715 | 2026.12.10.232943 | 2026-12-12 |
| rutube.ru | a live stream | any | **refused before download**: the preview shows "Live streams aren't supported yet", Add to queue stays disabled (M-6) | 2026.12.10.232943 | 2026-12-12 |
| youtube.com | the same video, link preview only | — | **bot-check wall, reported correctly**: "YouTube needs you to sign in. Add a cookies.txt file." (engine: `Sign in to confirm you're not a bot`); a second probe minutes later passed anonymously — YouTube's wall comes and goes per request on the proxy's exit address | 2026.12.10.232943 | 2026-12-12 |
| any | restart with an unfinished job | — | the job comes back held ("will stay paused until you resume it"); nothing starts by itself (Q-11) | — | 2026-12-12 |
| any | download folder missing | — | the job is held and the whole queue waits (N-6) — backend verified live; the banner is covered by `tests/queue-order.test.tsx` | — | 2026-12-12 |

### Defects the live run found (all fixed in PR #37 before the tag)

| Seen live | Cause | Fixed by |
| --- | --- | --- |
| With the default cookie source and no Chrome installed, every preview failed with the raw engine line `could not find chrome cookies database` | the phrase was classified `Unknown`; no fallback anywhere | the family is classified `AuthRequired` with its own sentence; preview, the job's metadata probe and the download each retry once without the browser flag |
| A job held for a missing folder showed "Starting…" forever, with no reason and no banner | the `add_to_queue` response carried a snapshot older than the worker's instant verdict and overwrote it; the folder hold was never carried by an event | a response is never applied over events logged while its command was in flight; the folder hold arrives by event |
| A finished row was labelled "Downloading" | the row preferred the last engine phase over the state | a terminal job is labelled by its state |
| A waiting job recovered after a restart offered only Pause and Cancel | queued + held rows never showed Resume | such a row offers Resume; Space resumes it |
| History recorded a 10 MB file as 400 MB | the entry stored the streamed total, not the finished file | the entry stores the file's size on disk |
| Files were named after the URL and had no thumbnail | the job's own metadata probe lacked the cookie fallback | same fallback as the preview |
| A YouTube row in History had no thumbnail | the thumbnail fetch ignored the proxy setting | thumbnails go through the same proxy resolution as the platform's downloads |
| Rutube previews had no thumbnail | the CDN host was not allowlisted | `pic.rtbcdn.ru` is allowlisted |

## 2. Read-only probes with the bundled engine

Recorded verbatim (engine output, exit codes) in [`platforms.md`](platforms.md).

| Host | Kind of link | Arguments | Result | Engine | Date |
| --- | --- | --- | --- | --- | --- |
| youtube.com | anonymous video | `--simulate` (through the proxy) | works | 2026.12.10.232943 | 2026-12-12 |
| youtube.com | anonymous video | `-f bestaudio` | works (opus) | 2026.12.10.232943 | 2026-12-12 |
| youtube.com | anonymous video | `-f 'bestvideo+bestaudio/best'` | works | 2026.12.10.232943 | 2026-12-12 |
| youtube.com | a channel's video tab | `--flat-playlist` | works | 2026.12.10.232943 | 2026-12-12 |
| instagram.com | a public post, anonymous | `--simulate` (through the proxy) | **login wall** (expected shape, kept in `auth_required`) | 2026.12.10.232943 | 2026-12-12 |
| vk.com | a restricted video / a deleted video | `--simulate` (direct) | the real failure shapes (`Access restricted`, `This video has been deleted`) | 2026.12.10.232943 | 2026-12-12 |
| vk.com | any video, with an unreachable proxy | `--proxy socks5h://127.0.0.1:9` | the proxy failure shape (X-6) | 2026.12.10.232943 | 2026-12-12 |
| rutube.ru | anonymous video, a missing video | `--simulate` (direct) | works; the "video missing" failure shape | 2026.12.10.232943 | 2026-12-12 |

## 3. Could not be verified from this network — stated plainly

- **A login-only YouTube video** (age-gated, members-only): no stable public
  link was available and no account was used. The sign-in path is covered by
  unit tests with recorded engine output only.
- **Instagram with cookies, and any Instagram download**: no Instagram
  account was available. The login wall was verified live; everything past it
  is unit-tested only.
- **An anonymous VK video download**: VK served its video catalog only after
  login from this network. VK's failure shapes were verified live; a
  successful VK download was not.
- **Video presets end-to-end** (Video · Universal MP4, Video · Best quality,
  M4A, Custom): the live runs above used Audio · MP3 only. The argument
  builder, the merge/MKV rescue and the re-encode rules are unit-tested
  against recorded engine output; no video file was produced through the
  window before the tag.
- **The windowed app on Windows and macOS**: each pipeline builds, installs
  or mounts its bundle and runs the bundled engine from it in CI; no human
  clicked through the app on those systems, and neither did this run.
- **The system trash on Windows and macOS**: the move is implemented by the
  `trash` crate and exercised in tests through a fake; it was not driven on a
  live Windows or macOS desktop.
- **A download mirror, its CDN purge and the landing notification token**:
  stub-verified only (`scripts/test-mirror.sh`); no cloud resource was
  created.

## 4. How to re-run the live part

Build the Linux AppImage, start it with an isolated profile, add one of the
links above per preset, and compare the file on disk with the History row:
the size shown there must be `stat` of the file, not what the engine
streamed. For YouTube or Instagram from a network that blocks them, enter the
proxy in Settings first — Winch never installs or changes one.
