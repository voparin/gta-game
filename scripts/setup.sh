#!/usr/bin/env bash
# Új gép beállítása: ellenőrzi az eszközöket, beállítja a git-azonosítót, lefuttatja a teszteket.
# Biztonságos: semmit nem töröl, nem pusholnak, nem telepít; csak ellenőriz és jelent.
# Használat (a repó gyökeréből):  bash scripts/setup.sh
cd "$(dirname "$0")/.." || exit 1
ok() { printf '  ✓ %s\n' "$1"; }
bad() { printf '  ✗ %s\n' "$1"; FAIL=1; }
FAIL=0

echo "== Eszközök"
command -v git >/dev/null && ok "git $(git --version | cut -d' ' -f3)" || bad "git hiányzik"
if command -v node >/dev/null; then
  v=$(node -p 'process.versions.node.split(".")[0]')
  [ "$v" -ge 22 ] && ok "node $(node -v)" || bad "node $(node -v): a szerverteszthez 22 vagy újabb kell"
else bad "node hiányzik (22 vagy újabb)"; fi
command -v gh >/dev/null && ok "gh (GitHub CLI)" || bad "gh hiányzik (a CI-figyeléshez és a belépéshez kell)"

echo "== GitHub-belépés"
if command -v gh >/dev/null && gh auth status >/dev/null 2>&1; then ok "gh be van jelentkezve"
else bad "nincs belépve: futtasd a  gh auth login  parancsot (böngészős jóváhagyás kell)"; fi

echo "== Git-azonosító (repó-szint)"
name=$(git config --local user.name); mail=$(git config --local user.email)
if [ -z "$name" ] || [ -z "$mail" ]; then
  if command -v gh >/dev/null && gh auth status >/dev/null 2>&1; then
    login=$(gh api user --jq .login); id=$(gh api user --jq .id)
    git config --local user.name "$login"
    git config --local user.email "${id}+${login}@users.noreply.github.com"
    ok "beállítva: $login (GitHub noreply e-mail)"
  else bad "nincs beállítva, és gh belépés nélkül nem tudom kitalálni"; fi
else ok "$name <$mail>"; fi

echo "== Repó"
branch=$(git rev-parse --abbrev-ref HEAD)
[ "$branch" = "main" ] && ok "ág: main" || bad "ág: $branch (csak a main ágra dolgozunk)"
git fetch -q origin 2>/dev/null && { [ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] && ok "naprakész az origin/main-nel" || echo "  ! eltér az origin/main-től (git pull?)"; }
ver=$(grep -m1 -o "VERSION = '[0-9.]*'" game.js | grep -o "[0-9.]*")
ok "verzió: $ver"

echo "== Tesztek"
if command -v node >/dev/null; then
  if node --check game.js && node tests/smoke.test.js >/dev/null && node --check server.js && node tests/server.test.js >/dev/null; then ok "mind a négy teszt sikeres"
  else bad "valamelyik teszt elbukott (futtasd külön, hogy lásd melyik)"; fi
fi

echo "== Csak a felhős szerver frissítéséhez kell (nem kötelező)"
command -v gcloud >/dev/null && ok "gcloud megvan" || echo "  - gcloud nincs: csak akkor kell, ha a server.js változik (lásd docs/ATVITEL.md)"

echo
[ "$FAIL" = 0 ] && echo "KÉSZ: a gép munkára kész." || echo "HIÁNYOSSÁG: javítsd a ✗ sorokat, majd futtasd újra."
exit $FAIL
