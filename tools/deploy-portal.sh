#!/bin/sh
# Publishes main to portal.bmcatlantic.eu (repo lerstein/bmcportal) and mail.bmcatlantic.eu (repo lerstein/bmcmail).
# Same files as main, with their own CNAME, a robots.txt that keeps search engines out, and no tools/.
# mail.* runs the app in mail-only mode (MAILMODUS in index.html, by hostname).
# Run after every push to main:  sh tools/deploy-portal.sh
set -e
cd "$(git rev-parse --show-toplevel)"
git fetch -q origin main
IDX=$(mktemp)
GIT_INDEX_FILE=$IDX git read-tree origin/main
GIT_INDEX_FILE=$IDX git rm -q --cached -r --ignore-unmatch tools CLAUDE.md README.md
RB=$(printf 'User-agent: *\nDisallow: /\n' | git hash-object -w --stdin)
GIT_INDEX_FILE=$IDX git update-index --add --cacheinfo 100644,$RB,robots.txt
for MAL in portal:bmcportal mail:bmcmail; do
  NAVN=${MAL%%:*}; REPO=${MAL#*:}
  CN=$(printf '%s.bmcatlantic.eu\n' "$NAVN" | git hash-object -w --stdin)
  GIT_INDEX_FILE=$IDX git update-index --add --cacheinfo 100644,$CN,CNAME
  TREE=$(GIT_INDEX_FILE=$IDX git write-tree)
  C=$(git commit-tree "$TREE" -m "Deploy teknisk-kontroll $(git rev-parse --short origin/main)")
  git push -q -f "https://github.com/lerstein/$REPO.git" "$C:refs/heads/main"
  echo "$NAVN.bmcatlantic.eu <- $(git rev-parse --short origin/main)"
done
rm -f "$IDX"
