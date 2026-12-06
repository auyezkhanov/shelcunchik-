#!/bin/bash
# usage: tools/deploy_pages.sh
# Publishes build/web (made by tools/export_web.sh) to the gh-pages branch of origin,
# which GitHub Pages serves at https://<user>.github.io/<repo>/.
# The branch holds only the latest build: each deploy replaces it.
set -e
cd "$(dirname "$0")/.."
[ -f build/web/index.html ] || { echo "no build/web: run tools/export_web.sh first"; exit 1; }
remote=$(git remote get-url origin)
rm -rf build/pages   # git-ignored scratch copy from the previous deploy
mkdir -p build/pages
cp build/web/* build/pages/
find build/pages -maxdepth 1 -name '*.import' -delete
touch build/pages/.nojekyll
cd build/pages
git init -q -b gh-pages
git add -A
git commit -q -m "deploy: web build $(date '+%Y-%m-%d %H:%M')"
git push -f "$remote" gh-pages
echo "pushed. First time only: repo Settings > Pages > Source: branch gh-pages, folder / (root)"
