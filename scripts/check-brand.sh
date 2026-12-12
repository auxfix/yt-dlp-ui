#!/usr/bin/env bash
# The brand gate (B-12): every user-facing name and string must agree with
# brand/brand.json, the single source of truth. Also enforces B-14: the old
# brand may appear only in the deliberate historical mentions listed below.
#
# Runs in the `frontend` job of ci.yml (`bash scripts/ci-step.sh check-brand
# bash scripts/check-brand.sh`) and works locally from a checkout:
#   bash scripts/check-brand.sh
set -euo pipefail

cd "$(dirname "$0")/.." || exit 1
root="$(pwd)"
brand="$root/brand/brand.json"

fail() { echo "check-brand: FAIL — $*"; exit 1; }
[ -f "$brand" ] || fail "missing brand/brand.json"

# read a top-level key from brand.json (node is preinstalled on all runners)
field() {
  node -p "require(process.argv[1])[process.argv[2]]" "$brand" "$1"
}
name=$(field name) || fail "brand.json unreadable"
slug=$(field slug)
product=$(field productName)
identifier=$(field identifier)
tagline=$(field tagline)
attribution=$(field attribution)

# 1. package.json name --------------------------------------------------------
pkg=$(node -p "require(process.argv[1]).name" "$root/package.json")
[ "$pkg" = "$slug" ] || fail "package.json name is '$pkg', brand.json slug is '$slug'"

# 2. Cargo.toml package name (first `name` under [package]) -------------------
cargo_name=$(awk '/^\[/{p=0} /^\[package\]/{p=1;next} p && /^name *=/{
  sub(/^name *= */, ""); gsub(/"/, ""); print; exit}' "$root/src-tauri/Cargo.toml")
[ "$cargo_name" = "$slug" ] || fail "Cargo.toml package name is '$cargo_name', brand.json slug is '$slug'"

# 3. tauri.conf.json productName / identifier / window title / binary name ----
tc_product=$(node -p "require(process.argv[1]).productName" "$root/src-tauri/tauri.conf.json")
[ "$tc_product" = "$product" ] || fail "tauri.conf.json productName is '$tc_product', brand.json says '$product'"
tc_ident=$(node -p "require(process.argv[1]).identifier" "$root/src-tauri/tauri.conf.json")
[ "$tc_ident" = "$identifier" ] || fail "tauri.conf.json identifier is '$tc_ident', brand.json says '$identifier'"
tc_title=$(node -p "require(process.argv[1]).app.windows[0].title" "$root/src-tauri/tauri.conf.json")
[ "$tc_title" = "$name" ] || fail "tauri.conf.json window title is '$tc_title', brand.json name is '$name'"
tc_bin=$(node -p "require(process.argv[1]).mainBinaryName" "$root/src-tauri/tauri.conf.json") || tc_bin=""
[ "$tc_bin" = "$slug" ] || fail "tauri.conf.json mainBinaryName is '$tc_bin', brand.json slug is '$slug'"

# 4. index.html title ----------------------------------------------------------
html_title=$(sed -n 's/.*<title>\(.*\)<\/title>.*/\1/p' "$root/index.html")
[ "$html_title" = "$name — $tagline" ] \
  || fail "index.html <title> is '$html_title', expected '$name — $tagline' from brand.json"

# 5. the shell strings (src/App.tsx renders them from src/strings.ts) ---------
grep -Fq "export const BRAND_NAME = \"$name\"" "$root/src/strings.ts" \
  || fail "src/strings.ts BRAND_NAME disagrees with brand.json name '$name'"
grep -Fq "export const TAGLINE = \"$tagline\"" "$root/src/strings.ts" \
  || fail "src/strings.ts TAGLINE disagrees with brand.json tagline '$tagline'"
grep -Fq "export const FOOTER = \"$name · $attribution\"" "$root/src/strings.ts" \
  || fail "src/strings.ts FOOTER must be '$name · $attribution' (name + attribution)"
grep -Fq 'from "./strings"' "$root/src/App.tsx" \
  || fail "src/App.tsx must take the brand strings from src/strings.ts"

# 6. the release script derives its title from brand.json ---------------------
grep -Fq 'brand/brand.json' "$root/scripts/ci-release.sh" \
  || fail "scripts/ci-release.sh must read the app name from brand/brand.json"
titles=$(grep -Fc -- '--title "$app_name $tag"' "$root/scripts/ci-release.sh")
[ "$titles" = 2 ] || fail "scripts/ci-release.sh must use --title \"\$app_name \$tag\" in both publish paths (found $titles)"

# 7. README first heading -------------------------------------------------------
heading=$(head -n 1 "$root/README.md")
[ "$heading" = "# $name" ] || fail "README.md first heading is '$heading', expected '# $name'"

# 8. the app icon is the master logo (byte-identical) --------------------------
cmp -s "$root/brand/logo.svg" "$root/src-tauri/app-icon.svg" \
  || fail "src-tauri/app-icon.svg must be a byte-identical copy of brand/logo.svg"

# 9. B-14: no stray old-brand strings ------------------------------------------
#    allowed: the dated historical mentions in CONTEXT.md, docs/context/*.md,
#    ASSIGNMENT-v0.1.0.md, the published v0.0.1 release notes and the v0.1.0 notes
#    (their "if you installed the 0.0.1 app" section is required by C-9) — plus
#    exactly ONE line each in src-tauri/src/migrate.rs (the legacy identifier
#    constant) and src/strings.ts (the import banner text).
pattern='yt''-ui|yt''ui|yt''-dlp-ui|youtube'' downloader' # assembled: this file must not match it
violations=$(git grep -n -i -E "$pattern" -- \
  ':!CONTEXT.md' ':!docs/context' ':!ASSIGNMENT-v0.1.0.md' ':!.github/release-notes/v0.0.1.md' ':!.github/release-notes/v0.1.0.md' \
  | grep -v -F 'src-tauri/src/migrate.rs:' | grep -v -F 'src/strings.ts:' || true)
if [ -n "$violations" ]; then
  echo "$violations"
  fail "old-brand strings outside the allowlist (file:line above)"
fi
for spec in src-tauri/src/migrate.rs src/strings.ts; do
  count=$(git grep -n -i -E "$pattern" -- "$spec" | wc -l)
  [ "$count" -eq 1 ] || fail "$spec must carry exactly one sanctioned old-brand line, found $count"
done

echo "check-brand: OK — everything agrees with brand/brand.json (name: $name, slug: $slug)"
