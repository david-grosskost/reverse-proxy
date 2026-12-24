#!/usr/bin/env bash
# Checks that the WAF lets a normal page through (/), then that it blocks a
# typical attack (a request for /.env) with a 403. Without the first check, a
# WAF blocking every site would look fine. Needs a site served by the proxy.
#
# @usage make waf@test [SITE=monsite.example.com]
set -euo pipefail
. "$(dirname "$0")/../lib.sh"

load_env waf@test

host="${SITE:-}"
if [ -z "$host" ]; then
  [ "$APP_ENV" = local ] \
    || die "waf@test : préciser un site servi par le proxy — make waf@test SITE=monsite.example.com"
  host="traefik.$LOCAL_DOMAIN"
fi

# Prints the HTTP code of a page of the site. curl prints 000 and fails when
# the site can't be reached: keep the code.
#
# @param string $1 Path
status () { curl -sk -o /dev/null -w '%{http_code}' "https://$host$1" || true; }

page="$(status /)"
case "$page" in
  403) die "waf@test : page normale BLOQUÉE, https://$host/ a répondu 403 — le WAF bloque les visiteurs : voir docs/depannage.md, « Tous les sites répondent 403 après une mise à jour »" ;;
  000) die "waf@test : site injoignable, https://$host/ ne répond pas — voir « make app@status »" ;;
esac
info "Page normale acceptée : https://$host/ a répondu $page."

attack="$(status /.env)"
[ "$attack" = 403 ] \
  || die "waf@test : attaque NON BLOQUÉE, https://$host/.env a répondu $attack au lieu de 403 — voir « make app@logs SERVICE=crowdsec »
  Lancé depuis un de nos serveurs ? Son adresse est autorisée dans CrowdSec : refaire le test depuis un PC, une seule fois."
info "WAF actif : https://$host/.env bloqué (403)."
