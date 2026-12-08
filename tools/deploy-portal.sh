#!/bin/sh
# Publishes main to portal.bmcatlantic.eu (repo lerstein/bmcportal, GitHub Pages).
# Same files as main, with CNAME = portal.bmcatlantic.eu, a robots.txt that keeps search engines out, and no tools/.
# Run after every push to main:  sh tools/deploy-portal.sh
set -e
cd "$(git rev-parse --show-toplevel)"
git fetch -q origin main
IDX=$(mktemp)
GIT_INDEX_FILE=$IDX git read-tree origin/main
GIT_INDEX_FILE=$IDX git rm -q --cached -r --ignore-unmatch tools CLAUDE.md README.md
CN=$(printf 'portal.bmcatlantic.eu\n' | git hash-object -w --stdin)
RB=$(printf 'User-agent: *\nDisallow: /\n' | git hash-object -w --stdin)
GIT_INDEX_FILE=$IDX git update-index --add --cacheinfo 100644,$CN,CNAME
GIT_INDEX_FILE=$IDX git update-index --add --cacheinfo 100644,$RB,robots.txt
TREE=$(GIT_INDEX_FILE=$IDX git write-tree); rm -f "$IDX"
C=$(git commit-tree "$TREE" -m "Deploy teknisk-kontroll $(git rev-parse --short origin/main)")
git push -q -f portal "$C:refs/heads/main"
echo "portal.bmcatlantic.eu <- $(git rev-parse --short origin/main)"
