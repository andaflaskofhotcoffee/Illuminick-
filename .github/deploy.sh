#!/usr/bin/env bash
# © 2027 Nicholas Kennard. All rights reserved. This tool is the exclusive intellectual property of Nicholas Kennard. Unauthorised use, reproduction, or distribution of this tool, in whole or in part, is strictly prohibited without the express written consent of Nicholas Kennard.
# Copies the site to netnerd over SFTP. Adds and replaces files. Never deletes any.
set -euo pipefail
cd "$(dirname "$0")/.."
folder="${SITE_FOLDER:-public_html}"
missing=; for n in NETNERD_SSH_KEY NETNERD_HOST NETNERD_USER NETNERD_PORT; do [ -n "${!n:-}" ] || missing="$missing $n"; done
if [ -n "$missing" ]; then echo "::notice::Nothing copied. These secrets are not set yet:$missing"; exit 0; fi
clean(){ printf '%s' "$1" | tr -d '[:space:]'; }
host=$(clean "$NETNERD_HOST"); host=${host#*://}; host=${host%%/*}; host=${host#*@}; user=$(clean "$NETNERD_USER"); port=$(clean "$NETNERD_PORT")

tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT; umask 077
printf '%s\n' "$NETNERD_SSH_KEY" | tr -d '\r' > "$tmp/key"
python3 .github/tidy_key.py "$tmp/key"
printf '#!/bin/sh\nprintf "%%s\\n" "$NETNERD_SSH_PASSPHRASE"\n' > "$tmp/ask"; chmod 700 "$tmp/ask"
export SSH_ASKPASS="$tmp/ask" SSH_ASKPASS_REQUIRE=force NETNERD_SSH_PASSPHRASE="${NETNERD_SSH_PASSPHRASE:-}"

ssh-keygen -y -P "${NETNERD_SSH_PASSPHRASE:-}" -f "$tmp/key" >/dev/null 2>"$tmp/why" || { if grep -q "incorrect passphrase" "$tmp/why" || grep -q ENCRYPTED "$tmp/key"; then echo "::error::NETNERD_SSH_PASSPHRASE does not open the key."; else echo "::error::NETNERD_SSH_KEY cannot be read as a key. Copy it again from cPanel."; fi; exit 1; }

# When the server does not answer, say which part failed. Prints no names or numbers.
knock(){ local r=0; timeout 10 bash -c 'exec 3<>"/dev/tcp/$1/$2"' _ "$1" "$2" 2>"$tmp/why" || r=$?
  if [ $r = 0 ]; then echo open; elif [ $r = 124 ]; then echo "no reply"; elif grep -qi refused "$tmp/why"; then echo refused; else echo unreachable; fi; }
explain(){ local ip site
  [[ "$port" =~ ^[0-9]+$ ]] || { echo "::error::NETNERD_PORT is not a number."; return; }
  ip=$(getent ahostsv4 "$host" | awk 'NR==1{print $1}') || true
  [ -n "$ip" ] || { echo "::error::NETNERD_HOST is not a server name that exists."; return; }
  site=$(getent ahostsv4 illuminick.co.uk | awk 'NR==1{print $1}') || true
  echo "::error::No SSH answer from the server. Saved port: $(knock "$host" "$port"). Port 22: $(knock "$host" 22). Web port 443: $(knock "$host" 443). Same address as illuminick.co.uk: $([ "$ip" = "$site" ] && echo yes || echo no)."; }

# The server's own key. Once saved in the repo, a different server is refused.
if [ -s .github/netnerd_known_hosts ]; then cp .github/netnerd_known_hosts "$tmp/known"
else
  ssh-keyscan -T 20 -p "$port" "$host" 2>/dev/null | awk '!/^#/ && NF==3 {print "netnerd", $2, $3}' > "$tmp/known" || true
  [ -s "$tmp/known" ] || { explain; exit 1; }
  echo "::warning::The server's key is not saved in the repo yet. Save these lines as .github/netnerd_known_hosts:"; cat "$tmp/known"
fi
# netnerd gives this account no shell, so everything goes over SFTP. Commands come from a file; "-" in front means a failure is fine.
files(){ sftp -q -o BatchMode=no -P "$port" -i "$tmp/key" -o IdentitiesOnly=yes -o PreferredAuthentications=publickey -o NumberOfPasswordPrompts=1 -o HostKeyAlias=netnerd -o UserKnownHostsFile="$tmp/known" -o StrictHostKeyChecking=yes -o ConnectTimeout=20 -b "$1" "$user@$host" >"$tmp/out" 2>&1 || { grep -v '^\*\* \|^sftp>' "$tmp/out" || true; return 1; }; }

echo pwd > "$tmp/hello"
# netnerd sometimes drops a connection, so try a few times before giving up
in=; for wait in 0 10 25; do sleep $wait; if files "$tmp/hello"; then in=1; break; fi; done
[ -n "$in" ] || { echo "::error::Could not sign in for file transfer. Check NETNERD_USER, the key and its password, that the key is authorised in cPanel, and that netnerd allows SFTP."; exit 1; }
# only copy into a folder that already holds this site
echo "get \"$folder/index.html\" \"$tmp/before.html\"" > "$tmp/look"
files "$tmp/look" && grep -q IllumiNick "$tmp/before.html" || { echo "::error::The folder '$folder' does not hold the IllumiNick site. Nothing copied."; exit 1; }

echo "${GITHUB_SHA:-test}" > version.txt # lets the last step ask the live site which version it is showing

# everything except dotfiles and the README, with the home page last
mapfile -t all < <(find . -type f -not -path './.*' -not -path './README.md' -not -path './index.html' | sed 's|^\./||' | sort); all+=(index.html)
find . -mindepth 1 -type d -not -path './.*' | sed 's|^\./||' | sort | while read -r d; do echo "-mkdir \"$folder/$d\""; echo "-chmod 755 \"$folder/$d\""; done > "$tmp/put"
chmod -R u=rwX,go=rX "${all[@]}"
for f in "${all[@]}"; do echo "put -p \"$f\" \"$folder/$f\""; done >> "$tmp/put"
files "$tmp/put" || { echo "::error::The copy stopped part way. Run it again."; exit 1; }

# read every file back and compare, so "copied" is only said when it is true
n=0; for f in "${all[@]}"; do n=$((n+1)); echo "get \"$folder/$f\" \"$tmp/back$n\""; done > "$tmp/check"
files "$tmp/check" || { echo "::error::Could not read the files back to check them."; exit 1; }
n=0; for f in "${all[@]}"; do n=$((n+1)); cmp -s "$f" "$tmp/back$n" || { echo "::error::$f did not arrive whole."; exit 1; }; done
echo "Copied and checked $n files."

[ -n "${GITHUB_SHA:-}" ] || exit 0
for wait in 0 8 20; do sleep $wait
  live=$(curl -fsS --max-time 20 "https://illuminick.co.uk/version.txt?v=$GITHUB_SHA-$wait" 2>"$tmp/why" | tr -d '[:space:]') || true
  [ "$live" != "$GITHUB_SHA" ] || break; done
if [ "$live" = "$GITHUB_SHA" ]; then echo "The live site is showing this version."
else echo "::warning::The files arrived, but the live site did not confirm this version. It answered: $(printf %s "$live" | tr -cd "[:alnum:] .<>" | head -c 80) $(head -c 200 "$tmp/why")"; fi
