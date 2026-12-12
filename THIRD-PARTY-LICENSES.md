# Third-Party Licenses

What Winch ships, under which license, and where its source lives. This
applies to every release artifact — the Linux AppImage and `.deb`, the
Windows NSIS installer, the macOS DMG — and to the engine binaries fetched
by `scripts/fetch-engine.sh` and replaced by the in-app **Update engine**
button.

## Bundled binaries

The installers embed the engine set from `src-tauri/engine/` (see
`bundle.resources` in `src-tauri/tauri.conf.json`). Binaries are fetched per
build OS by `scripts/fetch-engine.sh`; "Update engine" replaces only `yt-dlp`
with the newest nightly from the same upstream.

| Component | Upstream | License | Notes |
| --- | --- | --- | --- |
| yt-dlp (nightly) | [yt-dlp/yt-dlp-nightly-builds](https://github.com/yt-dlp/yt-dlp-nightly-builds) | **Unlicense** | yt-dlp is dedicated to the public domain ([The Unlicense](https://github.com/yt-dlp/yt-dlp/blob/master/LICENSE)). The nightly-builds repo carries no license file; its assets are yt-dlp builds under the same terms. Assets: `yt-dlp_linux`, `yt-dlp.exe`, `yt-dlp_macos` (already a universal binary). |
| ffmpeg, ffprobe (Linux, Windows) | [yt-dlp/FFmpeg-Builds](https://github.com/yt-dlp/FFmpeg-Builds), assets `ffmpeg-master-latest-linux64-gpl`, `ffmpeg-master-latest-win64-gpl` | **GPL-3.0-or-later** | See "Why GPL version 3" below. |
| ffmpeg, ffprobe (macOS) | [ffmpeg.martin-riedl.de](https://ffmpeg.martin-riedl.de), release builds for macOS arm64 and amd64 | **GPL-3.0-or-later** | Used because yt-dlp/FFmpeg-Builds publishes no macOS binaries. Signed builds of the current FFmpeg release that link against macOS system libraries only, published with SHA-256 checksums; the two architectures are joined with `lipo`. Same license: also configured `--enable-gpl --enable-version3`, with no `--enable-nonfree` — read from the binaries' embedded build configuration, and every pipeline re-checks it with `ffmpeg -L` (`scripts/ci-smoke.sh`). |
| deno | [denoland/deno](https://github.com/denoland/deno) | **MIT** | JS runtime required by yt-dlp's YouTube challenge solver. © 2018-2026 the Deno authors; full text: [licenses/deno-MIT.txt](licenses/deno-MIT.txt). On macOS the `aarch64` and `x86_64` builds are joined with `lipo`. |
| Microsoft Edge WebView2 bootstrapper (Windows only) | [Microsoft](https://developer.microsoft.com/microsoft-edge/webview2/) | Microsoft proprietary, redistributable | Embedded in the Windows installer by Tauri's bundler (`webviewInstallMode: downloadBootstrapper`). At install time it downloads the WebView2 Runtime on the user's machine; Winch itself redistributes only the bootstrapper, not the runtime. |

### Why GPL version 3

FFmpeg is LGPL-2.1-or-later by default and GPL-2.0-or-later once
`--enable-gpl` is given. Every build bundled here is *additionally* configured
with `--enable-version3`, which upgrades the license to
**GPL-3.0-or-later** ([ffmpeg.org/legal.html](https://ffmpeg.org/legal.html)).
The binary says so itself:

```
$ ffmpeg -L
ffmpeg is free software; you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation; either version 3 of the License, or
(at your option) any later version.
```

Full text: [licenses/gpl-3.0.txt](licenses/gpl-3.0.txt).

> **Correction (v0.1.0):** the v0.0.1 release notes and this file stated
> "GPL-2.0-or-later" and shipped the GPL-2.0 text. That was wrong for the
> binaries actually bundled, which were GPL-3.0-or-later builds all along.
> The published v0.0.1 notes are corrected together with the v0.1.0 release,
> and this file now matches the binaries.

### ffplay — intentionally not bundled

`ffplay` ships inside the same FFmpeg build archives and would carry the same
GPL-3.0-or-later terms, but it is a media player that neither yt-dlp nor
Winch ever invokes. `scripts/fetch-engine.sh` extracts only ffmpeg and
ffprobe and deletes a stale `ffplay`/`ffplay.exe` left behind by an older
fetch, so it cannot end up in a bundle. The app's preflight never looks for
it.

### Full component inventory

Every binary that can end up in a bundle or an app-data engine update, and
its license:

| Binary | License | Ships in bundles? |
| --- | --- | --- |
| yt-dlp (nightly) | Unlicense | yes (also replaced by "Update engine") |
| ffmpeg | GPL-3.0-or-later | yes |
| ffprobe | GPL-3.0-or-later | yes |
| deno | MIT | yes |
| ffplay | GPL-3.0-or-later | **no** (excluded on purpose) |

### Verifiable binaries

Nothing is bundled on trust. At build time `scripts/fetch-engine.sh`
verifies every archive against the SHA-256 that its upstream publishes next
to it — `SHA2-256SUMS` for yt-dlp, `checksums.sha256` for FFmpeg-Builds, a
per-archive `.sha256` for the macOS ffmpeg builds and `.sha256sum` for deno —
and aborts on a mismatch. Every release also carries a `SHA256SUMS` file for
the artifacts themselves, so a download can be checked the same way.

### yt-dlp's own embedded components

The yt-dlp standalone binaries are official upstream builds, redistributed
unmodified. They embed their own runtime (Python, the PyInstaller
bootloader, `curl_cffi` and friends); the notices for those components live
with [yt-dlp](https://github.com/yt-dlp/yt-dlp#license-and-copyright) and
their respective upstreams.

## FFmpeg source availability (GPL compliance)

The GPL requires that recipients of the binaries can obtain the corresponding
source:

- The source is the [FFmpeg git tree](https://github.com/FFmpeg/FFmpeg) at
  the revision the build was cut from, together with the build scripts that
  produced it: [yt-dlp/FFmpeg-Builds](https://github.com/yt-dlp/FFmpeg-Builds)
  for Linux and Windows, and [Martin Riedl's ffmpeg build script](https://git.martin-riedl.de/ffmpeg/build-script)
  for macOS — all public.
- **Written offer:** for any Winch release, the maintainers will provide the
  complete corresponding source for the bundled ffmpeg/ffprobe binaries on
  request, at no more than the cost of physical distribution. This offer
  accompanies every distribution and remains valid for as long as the binaries
  are distributed, and for at least three years thereafter.

Winch runs ffmpeg/ffprobe/yt-dlp/deno as **separate OS processes** (spawned
with arguments, communicating over pipes). They are independent programs; the
GPL terms of the FFmpeg binaries do not extend to Winch's own source code.

## Installer scaffolding

The installers are produced by standard packaging tools that add no copyleft
obligation to Winch's own code:

| Component | License | Used for |
| --- | --- | --- |
| AppImage runtime ([AppImageKit](https://github.com/AppImage/AppImageKit)) | MIT | the Linux AppImage |
| NSIS ([nsis.sourceforge.io](https://nsis.sourceforge.io)) | zlib/libpng license (compression modules under their own licenses) | the Windows installer |

## Rust dependencies

The resolved tree contains 563 crates (`src-tauri/Cargo.lock` — the exact,
reproducible list), 562 of them external. **Every one declares a permissive
licence and none applies copyleft.** This was re-verified on 2026-12-12 for
the v0.1.0 lockfile: the declared licence of every locked crate version was
read from the crates.io API (`GET /api/v1/crates/<name>/<version>`), one
request per crate, with no lookup unanswered. The mix is dominated by MIT and
Apache-2.0 (often as a choice), with smaller numbers of Unicode-3.0, Zlib,
ISC, BSD-2-Clause, BSD-3-Clause, BSL-1.0, 0BSD, CDLA-Permissive-2.0
(webpki-root-certs), MPL-2.0, and `Apache-2.0 WITH LLVM-exception`. Three
expressions deserve a word: `r-efi` offers `MIT OR Apache-2.0 OR
LGPL-2.1-or-later` — a choice, and the MIT option applies, so no copyleft
obligation follows; `aws-lc-sys` is `ISC AND (Apache-2.0 OR ISC) AND OpenSSL`
(the OpenSSL licence, permissive, with its advertising clause); and the
MPL-2.0 crates (file-level copyleft for patches to their own files) are
published crate sources, available from their upstream repositories listed in
`Cargo.lock`. Added in PR 4: `tauri-plugin-opener`
(MIT OR Apache-2.0 — the cookies-guide opener, capability-scoped to the
website host) and the `socks` feature of `reqwest` (same crate, permissive,
TLS backend unchanged). Added in PR 5 as direct dependencies (both were
already in the tree as transitive crates of Tauri): `libc` (MIT OR
Apache-2.0 — the Unix `statvfs` free-space query) and `windows-sys`
(MIT OR Apache-2.0, `Win32_Storage` feature only — the Windows
`GetDiskFreeSpaceExW` query). Added in PR 8: `tauri-plugin-clipboard-manager`
(MIT OR Apache-2.0 — the copy-path clipboard behind the Rust
`copy_file_path` command; capability `clipboard-manager:allow-write-text`),
and `tauri-plugin-opener` (PR 4) gains the path permissions
`opener:allow-open-path` and `opener:allow-reveal-item-in-dir`, scoped to
`$HOME/**` and `$DOWNLOAD/**`. Added in PR 9: `trash` (MIT OR Apache-2.0 —
the cross-platform system-trash move behind the `delete_history_file`
command: Windows Recycle Bin, macOS Trash, freedesktop trash on Linux).

## Frontend & tooling

| Component | License |
| --- | --- |
| React / react-dom | MIT |
| Tauri (framework + runtime) | MIT OR Apache-2.0 |
| @tauri-apps/api, @tauri-apps/plugin-dialog | MIT OR Apache-2.0 |
| TypeScript, Vite, Vitest, Testing Library (build/test only) | MIT / Apache-2.0 |

Standard MIT permission notice (applies to all MIT-licensed components above;
each package's own LICENSE file carries the verbatim text and copyright line):

> Permission is hereby granted, free of charge, to any person obtaining a copy
> of this software and associated documentation files (the "Software"), to deal
> in the Software without restriction, including without limitation the rights
> to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
> copies of the Software, and to permit persons to whom the Software is
> furnished to do so, subject to the following conditions:
>
> The above copyright notice and this permission notice shall be included in
> all copies or substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
> IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
> FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
> AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
> LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
> OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
> SOFTWARE.

## Winch itself

MIT — see [LICENSE](LICENSE). Bundling the GPL-licensed FFmpeg binaries does
not change this: they remain separate, GPL-licensed programs within the
bundle, and Winch's own code stays under MIT.
