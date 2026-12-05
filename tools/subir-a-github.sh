#!/usr/bin/env bash
# Crea D-EngineCrew/Rewrite-Round2-MOBILE y sube todo por tandas (Termux).
set -e
cd "$(dirname "$0")/.."
OWNER="D-EngineCrew"; REPO="Rewrite-Round2-MOBILE"
git config --global user.name  "D-EngineCrew"
git config --global user.email "dylanalvarezandre60@gmail.com"
git config --global http.postBuffer 524288000
[ -d .git ] || git init -b main

if ! git remote get-url origin >/dev/null 2>&1; then
  if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
    gh repo create "$OWNER/$REPO" --private --description "Sonic Round 2 - port Android (APK)" || true
  else
    echo "gh no esta logueado: crea el repo vacio $OWNER/$REPO en github.com y vuelve a correr esto."
  fi
  git remote add origin "https://github.com/$OWNER/$REPO.git"
fi

push(){ git push -u origin main 2>&1 | tail -2; }
commit(){ git add -A -- "$@" && (git diff --cached --quiet || git commit -q -m "add: $*"); }

commit .github tools mobile README.md .gitignore; push
commit assets; push
for d in mods/Sonic/*; do
  [ -e "$d" ] || continue
  echo ">> $d"; commit "$d"; push
done
echo "Listo: https://github.com/$OWNER/$REPO  ->  pestana Actions"
