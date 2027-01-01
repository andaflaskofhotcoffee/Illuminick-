#!/usr/bin/env bash
# © 2027 Nicholas Kennard. All rights reserved. This tool is the exclusive intellectual property of Nicholas Kennard. Unauthorised use, reproduction, or distribution of this tool, in whole or in part, is strictly prohibited without the express written consent of Nicholas Kennard.
# Copies the site to netnerd over SSH. Adds and replaces files. Never deletes any.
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
run(){ ssh -p "$port" -i "$tmp/key" -o IdentitiesOnly=yes -o PreferredAuthentications=publickey -o NumberOfPasswordPrompts=1 -o HostKeyAlias=netnerd -o UserKnownHostsFile="$tmp/known" -o StrictHostKeyChecking=yes -o ConnectTimeout=20 "$user@$host" "$@"; }

run true </dev/null || { echo "::error::Could not sign in. Check NETNERD_USER, the key and its password, and that the key is authorised in cPanel."; exit 1; }
q=$(printf '%q' "$folder")
# only copy into a folder that already holds this site
run "grep -q IllumiNick $q/index.html" </dev/null || { echo "::error::The folder '$folder' does not hold the IllumiNick site. Nothing copied."; exit 1; }
# everything except dotfiles and the README
shopt -s nullglob; items=(); for f in *; do [ "$f" = README.md ] || items+=("$f"); done
tar --owner=0 --group=0 --mode='u=rwX,go=rX' -czf "$tmp/site.tgz" -- "${items[@]}"
run "tar -xzf - --no-same-owner --no-overwrite-dir -C $q" < "$tmp/site.tgz"
echo "Copied: ${items[*]}"
