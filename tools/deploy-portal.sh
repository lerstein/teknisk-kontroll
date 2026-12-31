#!/bin/sh
# Publishes main to portal.bmcatlantic.eu (repo lerstein/bmcportal) and mail.bmcatlantic.eu (repo lerstein/bmcmail).
# Same files as main, with their own CNAME, a robots.txt that keeps search engines out, and no tools/.
# mail.* runs the app in mail-only mode (MAILMODUS in index.html, by hostname).
# Also copies the same files to the Hetzner web hotel (public_html/portal and public_html/mail) when the ssh host
# «bmcatlantic» is set up (~/.ssh/config, key ~/.ssh/bmcatlantic) – see CLAUDE.md.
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

# Hetzner web hotel (www58.your-server.de) – same files, plus .htaccess so the app updates at once.
if ssh -q -o BatchMode=yes -o ConnectTimeout=10 bmcatlantic true 2>/dev/null; then
  TMP=$(mktemp -d); chmod 755 "$TMP"
  git archive origin/main | tar -x -C "$TMP"
  rm -rf "$TMP/tools" "$TMP/CLAUDE.md" "$TMP/README.md" "$TMP/CNAME"
  printf 'User-agent: *\nDisallow: /\n' > "$TMP/robots.txt"
  cat > "$TMP/.htaccess" <<'HT'
Options -Indexes
<IfModule mod_rewrite.c>
  RewriteEngine On
  RewriteCond %{HTTPS} !=on
  RewriteRule ^ https://%{HTTP_HOST}%{REQUEST_URI} [R=301,L]
</IfModule>
<IfModule mod_headers.c>
  <FilesMatch "\.(html|js|webmanifest)$">
    Header set Cache-Control "no-cache"
  </FilesMatch>
  Header always set Strict-Transport-Security "max-age=31536000"
  Header always set X-Content-Type-Options "nosniff"
  Header always set X-Frame-Options "SAMEORIGIN"
  Header always set Referrer-Policy "strict-origin-when-cross-origin"
</IfModule>
# Compressed: the page is ~600 kB of text. The ETag gets a -gzip suffix; strip it from the browser's question, or it never gets a 304.
<IfModule mod_deflate.c>
  <IfModule mod_filter.c>
    AddOutputFilterByType DEFLATE text/html text/css text/plain application/javascript text/javascript application/json application/manifest+json image/svg+xml
  </IfModule>
  <IfModule mod_headers.c>
    RequestHeader edit "If-None-Match" "-gzip\"" "\""
  </IfModule>
</IfModule>
HT
  for NAVN in portal mail; do
    # Only Bandidos uses these hosts: put the BMC name and icons in the static <head>, so iPhone's «Add to Home Screen»
    # suggests the right name (it does not always see what the inline script sets). mail.* is called BMC Mail.
    APP="BMC Portal"; [ "$NAVN" = mail ] && APP="BMC Mail"
    UT=$(mktemp -d); chmod 755 "$UT"; cp -Rp "$TMP/." "$UT/"
    APP="$APP" perl -0pi -e 's#content="RC Portal"#content="$ENV{APP}"#; s#<title>RC Portal</title>#<title>$ENV{APP}</title>#;
      s#href="manifest.webmanifest"#href="manifest-bmc.webmanifest"#; s#rel="apple-touch-icon" href="icon-180.png"#rel="apple-touch-icon" href="icon-bmc-180.png"#;
      s#href="icon-192.png"#href="icon-bmc-192.png"#; s#= .BMC Portal.;#= "$ENV{APP}";#g' "$UT/index.html"
    APP="$APP" perl -pi -e 's#"(short_)?name": "BMC Portal"#"$1name": "$ENV{APP}"#' "$UT/manifest-bmc.webmanifest"
    rsync -rlptz --chmod=Du=rwx,Dgo=rx,Fu=rw,Fgo=r --delete --exclude /api --exclude /bmc "$UT/" "bmcatlantic:public_html/$NAVN/"
    rm -rf "$UT"
    echo "Hetzner $NAVN.bmcatlantic.eu <- $(git rev-parse --short origin/main)"
  done
  rm -rf "$TMP"
else
  echo "Hetzner: ssh host bmcatlantic not reachable – skipped"
fi
