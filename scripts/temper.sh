#!/usr/bin/env bash
set -euo pipefail

# temper.sh — Shared-Server-Safe AWS Lightsail CLI for Temper (`ssh lightsail`)
# - Append-only Caddyfile (backs up first, never overwrites other projects)
# - Scoped pm2 commands (only touches temper-web & temper-worker, never `pm2 restart all`)
# - Dedicated local port (default 3040 via TEMPER_PORT, avoids port 3000 collisions)
#
# Chains cleanly with Cloud-Mode:
#   fetch-temper-bundles.sh && apply-temper-bundles.sh && temper.sh --update

SSH_HOST="${TEMPER_SSH_HOST:-lightsail}"
REPO_URL="${TEMPER_REPO_URL:-https://github.com/deyoungjohn/temper.git}"
APP_DIR="${TEMPER_APP_DIR:-/opt/temper}"
BRANCH="${TEMPER_BRANCH:-main}"
DOMAIN="${TEMPER_DOMAIN:-temper.incepture.dev}"
PORT="${TEMPER_PORT:-3040}"
LOCAL_ENV="${TEMPER_ENV_FILE:-$HOME/Projects/temper-lab/temper/.env.local}"
BACKUP_DIR="${TEMPER_BACKUP_DIR:-/opt/temper-backups}"
LOCAL_BACKUPS="${TEMPER_LOCAL_BACKUPS:-$HOME/Projects/temper-lab/backups}"

usage() {
  cat <<'EOF'
Usage: temper.sh <flag> [arg]

  --setup               Initial Lightsail bootstrap (Node 20, pm2, Caddy append-only, clone, env, build, start)
  --update              Pull latest main, build, reload temper-web & temper-worker, verify /api/health
  --env [file]          Upload .env.local (chmod 600) and reload temper-web & temper-worker
  --smoke [url]         Run full 23-point UI + API smoke test (default: https://temper.incepture.dev)
  --status              Show commit, temper pm2 apps, Caddy, disk/RAM, /api/health & /api/webhook/tv
  --logs [web|worker|caddy]
                        Tail logs for Temper only (default: temper-web + temper-worker)
  --restart             Restart temper-web & temper-worker only (leaves other server apps untouched)
  --backup              Create server backup (.env.local, Caddyfile, pm2, SHA, optional pg_dump) & pull locally
  --rollback [ref]      Roll back to ref (default: HEAD~1), rebuild & reload Temper apps
  --ssh                 Open SSH shell in /opt/temper
  -h, --help            Show this help

Environment overrides:
  TEMPER_SSH_HOST=lightsail   TEMPER_DOMAIN=temper.incepture.dev   TEMPER_PORT=3040

Examples:
  temper.sh --setup
  fetch-temper-bundles.sh && apply-temper-bundles.sh && temper.sh --update
  temper.sh --status
  temper.sh --backup
EOF
}

run_ssh() {
  ssh -o ServerAliveInterval=30 -o ServerAliveCountMax=6 "$SSH_HOST" "$@"
}

push_env() {
  local src="${1:-$LOCAL_ENV}"
  local required="${2:-false}"
  if [ -f "$src" ]; then
    echo "==> Syncing $src -> ${SSH_HOST}:${APP_DIR}/.env.local"
    run_ssh "mkdir -p '${APP_DIR}'"
    scp -q "$src" "${SSH_HOST}:${APP_DIR}/.env.local"
    run_ssh "chmod 600 '${APP_DIR}/.env.local'"
  elif [ "$required" = "true" ]; then
    echo "Error: env file not found: $src" >&2
    exit 1
  else
    echo "==> No local $src found (keeping remote .env.local)"
  fi
}

cmd_setup() {
  echo "==> Bootstrapping Temper on ${SSH_HOST} (${DOMAIN} -> 127.0.0.1:${PORT})"
  run_ssh "bash -s" -- "$REPO_URL" "$APP_DIR" "$BRANCH" <<'REMOTE'
set -euo pipefail
[ -s "$HOME/.nvm/nvm.sh" ] && source "$HOME/.nvm/nvm.sh" || true
[ -f "$HOME/.profile" ] && source "$HOME/.profile" || true
export PATH="$HOME/.volta/bin:$HOME/.fnm:$HOME/.local/share/fnm:$HOME/.npm-global/bin:$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin:$PATH"
NPM_PREFIX_BIN="$(npm prefix -g 2>/dev/null || true)/bin"
[ -d "$NPM_PREFIX_BIN" ] && export PATH="$NPM_PREFIX_BIN:$PATH"
pm2() {
  local bin
  bin="$(type -P pm2 || true)"
  if [ -n "$bin" ]; then "$bin" "$@"; else npx -y pm2 "$@"; fi
}
REPO_URL="$1"; APP_DIR="$2"; BRANCH="$3"

if ! command -v node >/dev/null 2>&1 || [ "$(node -v | sed 's/^v//' | cut -d. -f1)" -lt 20 ]; then
  curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
  sudo apt-get install -y nodejs
fi
command -v git >/dev/null 2>&1 || { sudo apt-get update && sudo apt-get install -y git; }
command -v pm2 >/dev/null 2>&1 || npm install -g pm2 || sudo npm install -g pm2
if ! command -v caddy >/dev/null 2>&1; then
  sudo apt-get install -y debian-keyring debian-archive-keyring apt-transport-https curl
  curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' | sudo gpg --dearmor -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
  curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' | sudo tee /etc/apt/sources.list.d/caddy-stable.list >/dev/null
  sudo apt-get update && sudo apt-get install -y caddy
fi

if [ ! -d "${APP_DIR}/.git" ]; then
  sudo mkdir -p "${APP_DIR}"
  sudo chown -R "$USER:$USER" "${APP_DIR}"
  git clone --branch "${BRANCH}" "${REPO_URL}" "${APP_DIR}"
else
  cd "${APP_DIR}"
  git fetch origin "${BRANCH}" && git checkout "${BRANCH}" && git pull --ff-only origin "${BRANCH}"
fi
REMOTE

  push_env "$LOCAL_ENV" "false"

  run_ssh "bash -s" -- "$APP_DIR" "$DOMAIN" "$PORT" <<'REMOTE'
set -euo pipefail
[ -s "$HOME/.nvm/nvm.sh" ] && source "$HOME/.nvm/nvm.sh" || true
[ -f "$HOME/.profile" ] && source "$HOME/.profile" || true
export PATH="$HOME/.volta/bin:$HOME/.fnm:$HOME/.local/share/fnm:$HOME/.npm-global/bin:$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin:$PATH"
NPM_PREFIX_BIN="$(npm prefix -g 2>/dev/null || true)/bin"
[ -d "$NPM_PREFIX_BIN" ] && export PATH="$NPM_PREFIX_BIN:$PATH"
pm2() {
  local bin
  bin="$(type -P pm2 || true)"
  if [ -n "$bin" ]; then "$bin" "$@"; else npx -y pm2 "$@"; fi
}
APP_DIR="$1"; DOMAIN="$2"; PORT="$3"
cd "${APP_DIR}"
[ -f ".env.local" ] || { cp .env.example .env.local && chmod 600 .env.local; }

npm ci
npm run build

# Start/reload ONLY temper-web (on dedicated PORT) and temper-worker
set -a; source .env.local; set +a
export PORT="${PORT}"

if pm2 describe temper-web >/dev/null 2>&1; then
  pm2 delete temper-web >/dev/null 2>&1 || true
fi
pm2 start "$([ -x "${APP_DIR}/node_modules/.bin/next" ] && echo "${APP_DIR}/node_modules/.bin/next" || echo "${APP_DIR}/apps/web/node_modules/.bin/next")" \
  --name temper-web \
  --cwd "${APP_DIR}/apps/web" \
  --max-memory-restart 900M \
  -- start -H 127.0.0.1 -p "${PORT}"

if pm2 describe temper-worker >/dev/null 2>&1; then
  pm2 reload temper-worker --update-env
else
  pm2 start "${APP_DIR}/apps/worker/dist/index.js" \
    --name temper-worker \
    --cwd "${APP_DIR}/apps/worker" \
    --max-memory-restart 512M
fi
pm2 save

# Append-only Caddyfile update (never overwrites existing sites!)
CADDYFILE="/etc/caddy/Caddyfile"
sudo touch "${CADDYFILE}"
if sudo grep -qF "${DOMAIN}" "${CADDYFILE}"; then
  echo "==> Caddy block for ${DOMAIN} already exists in ${CADDYFILE} — leaving untouched (append-only)."
else
  BACKUP="${CADDYFILE}.bak.$(date -u +%Y%m%d-%H%M%S)"
  sudo cp "${CADDYFILE}" "${BACKUP}"
  echo "==> Backed up ${CADDYFILE} -> ${BACKUP}"

  sudo tee -a "${CADDYFILE}" >/dev/null <<EOF

# BEGIN TEMPER (${DOMAIN})
${DOMAIN} {
  encode zstd gzip

  reverse_proxy 127.0.0.1:${PORT} {
    health_uri /api/health
    health_interval 30s
    health_timeout 5s
  }

  header {
    Strict-Transport-Security "max-age=31536000; includeSubDomains; preload"
    X-Content-Type-Options "nosniff"
    Referrer-Policy "strict-origin-when-cross-origin"
  }
}
# END TEMPER (${DOMAIN})
EOF

  if ! sudo caddy validate --config "${CADDYFILE}"; then
    echo "Caddy validation failed! Restoring ${BACKUP}..." >&2
    sudo cp "${BACKUP}" "${CADDYFILE}"
    exit 1
  fi
  sudo systemctl reload caddy
  echo "==> Appended ${DOMAIN} -> 127.0.0.1:${PORT} and reloaded Caddy cleanly."
fi

for i in $(seq 1 20); do
  curl -fsS "http://127.0.0.1:${PORT}/api/health" && { echo ""; exit 0; }
  sleep 0.5
done
echo "Warning: /api/health on port ${PORT} did not respond in 10s — check 'temper.sh --logs'" >&2
REMOTE
}

cmd_update() {
  echo "==> Updating Temper on ${SSH_HOST} (${BRANCH}, port ${PORT})"
  run_ssh "bash -s" -- "$APP_DIR" "$BRANCH" "$PORT" <<'REMOTE'
set -euo pipefail
[ -s "$HOME/.nvm/nvm.sh" ] && source "$HOME/.nvm/nvm.sh" || true
[ -f "$HOME/.profile" ] && source "$HOME/.profile" || true
export PATH="$HOME/.volta/bin:$HOME/.fnm:$HOME/.local/share/fnm:$HOME/.npm-global/bin:$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin:$PATH"
NPM_PREFIX_BIN="$(npm prefix -g 2>/dev/null || true)/bin"
[ -d "$NPM_PREFIX_BIN" ] && export PATH="$NPM_PREFIX_BIN:$PATH"
pm2() {
  local bin
  bin="$(type -P pm2 || true)"
  if [ -n "$bin" ]; then "$bin" "$@"; else npx -y pm2 "$@"; fi
}
APP_DIR="$1"; BRANCH="$2"; PORT="$3"
cd "${APP_DIR}"

PREV="$(git rev-parse --short HEAD)"
git fetch origin "${BRANCH}"
git checkout -- package-lock.json 2>/dev/null || true
git checkout "${BRANCH}"
git pull --ff-only origin "${BRANCH}"
NEXT="$(git rev-parse --short HEAD)"
echo "==> ${PREV} -> ${NEXT}"

npm ci
npm run build

if [ -f ".env.local" ]; then set -a; source .env.local; set +a; fi
export PORT="${PORT}"

if pm2 describe temper-web >/dev/null 2>&1; then
  pm2 reload temper-web --update-env
else
  pm2 start "$([ -x "${APP_DIR}/node_modules/.bin/next" ] && echo "${APP_DIR}/node_modules/.bin/next" || echo "${APP_DIR}/apps/web/node_modules/.bin/next")" \
    --name temper-web \
    --cwd "${APP_DIR}/apps/web" \
    --max-memory-restart 900M \
    -- start -H 127.0.0.1 -p "${PORT}"
fi

if pm2 describe temper-worker >/dev/null 2>&1; then
  pm2 reload temper-worker --update-env
else
  pm2 start "${APP_DIR}/apps/worker/dist/index.js" \
    --name temper-worker \
    --cwd "${APP_DIR}/apps/worker" \
    --max-memory-restart 512M
fi
pm2 save

# Note: /etc/caddy/Caddyfile is never touched on --update (append-only during --setup)
for i in $(seq 1 20); do
  curl -fsS "http://127.0.0.1:${PORT}/api/health" && { echo ""; exit 0; }
  sleep 0.5
done
echo "Health check failed on port ${PORT}!" >&2
exit 1
REMOTE
}

cmd_env() {
  push_env "${1:-$LOCAL_ENV}" "true"
  run_ssh "bash -s" -- "$APP_DIR" "$PORT" <<'REMOTE'
set -euo pipefail
[ -s "$HOME/.nvm/nvm.sh" ] && source "$HOME/.nvm/nvm.sh" || true
[ -f "$HOME/.profile" ] && source "$HOME/.profile" || true
export PATH="$HOME/.volta/bin:$HOME/.fnm:$HOME/.local/share/fnm:$HOME/.npm-global/bin:$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin:$PATH"
NPM_PREFIX_BIN="$(npm prefix -g 2>/dev/null || true)/bin"
[ -d "$NPM_PREFIX_BIN" ] && export PATH="$NPM_PREFIX_BIN:$PATH"
pm2() {
  local bin
  bin="$(type -P pm2 || true)"
  if [ -n "$bin" ]; then "$bin" "$@"; else npx -y pm2 "$@"; fi
}
APP_DIR="$1"; PORT="$2"
cd "${APP_DIR}"
set -a; source .env.local; set +a
export PORT="${PORT}"
pm2 reload temper-web --update-env
pm2 reload temper-worker --update-env
pm2 save
for i in $(seq 1 20); do
  curl -fsS "http://127.0.0.1:${PORT}/api/health" && { echo ""; exit 0; }
  sleep 0.5
done
echo "Health check timed out on port ${PORT} — run 'temper.sh --logs web'" >&2
exit 1
REMOTE
}

cmd_status() {
  run_ssh "bash -s" -- "$APP_DIR" "$DOMAIN" "$PORT" <<'REMOTE'
set -euo pipefail
[ -s "$HOME/.nvm/nvm.sh" ] && source "$HOME/.nvm/nvm.sh" || true
[ -f "$HOME/.profile" ] && source "$HOME/.profile" || true
export PATH="$HOME/.volta/bin:$HOME/.fnm:$HOME/.local/share/fnm:$HOME/.npm-global/bin:$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin:$PATH"
NPM_PREFIX_BIN="$(npm prefix -g 2>/dev/null || true)/bin"
[ -d "$NPM_PREFIX_BIN" ] && export PATH="$NPM_PREFIX_BIN:$PATH"
pm2() {
  local bin
  bin="$(type -P pm2 || true)"
  if [ -n "$bin" ]; then "$bin" "$@"; else npx -y pm2 "$@"; fi
}
APP_DIR="$1"; DOMAIN="$2"; PORT="$3"
echo "==> Commit:  $(git -C "${APP_DIR}" log -n 1 --oneline 2>/dev/null || echo 'not installed')"
echo "==> Caddy:   $(sudo systemctl is-active caddy 2>/dev/null || echo 'inactive')"
echo "==> Port:    127.0.0.1:${PORT}"
echo "==> Disk:    $(df -h / | awk 'NR==2 {print $3 "/" $2 " (" $5 ")"}')"
echo "==> Memory:  $(free -h | awk 'NR==2 {print $3 "/" $2}')"
echo ""
pm2 describe temper-web 2>/dev/null | grep -E "status|uptime|memory|restarts" || echo "temper-web: not running"
echo "---"
pm2 describe temper-worker 2>/dev/null | grep -E "status|uptime|memory|restarts" || echo "temper-worker: not running"
echo ""
echo "==> Health:  $(curl -sS "http://127.0.0.1:${PORT}/api/health" || echo 'UNREACHABLE')"
echo "==> Webhook: $(curl -sS "http://127.0.0.1:${PORT}/api/webhook/tv" | head -c 220 || echo 'UNREACHABLE')"
echo "==> HTTPS:   $(curl -sS --max-time 5 "https://${DOMAIN}/api/health" || echo 'PENDING')"
REMOTE
}

cmd_logs() {
  case "${1:-all}" in
    web)    run_ssh -t "pm2 logs temper-web --lines 100" ;;
    worker) run_ssh -t "pm2 logs temper-worker --lines 100" ;;
    caddy)  run_ssh -t "sudo journalctl -u caddy -n 100 -f" ;;
    *)      run_ssh -t "pm2 logs temper-web temper-worker --lines 100" ;;
  esac
}

cmd_restart() {
  run_ssh "pm2 restart temper-web temper-worker --update-env"
}

cmd_backup() {
  local ts archive
  ts="$(date -u +%Y%m%d-%H%M%S)"
  archive="temper-backup-${ts}.tar.gz"
  echo "==> Creating backup ${archive} on ${SSH_HOST}"
  run_ssh "bash -s" -- "$APP_DIR" "$BACKUP_DIR" "$archive" <<'REMOTE'
set -euo pipefail
[ -s "$HOME/.nvm/nvm.sh" ] && source "$HOME/.nvm/nvm.sh" || true
[ -f "$HOME/.profile" ] && source "$HOME/.profile" || true
export PATH="$HOME/.volta/bin:$HOME/.fnm:$HOME/.local/share/fnm:$HOME/.npm-global/bin:$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin:$PATH"
NPM_PREFIX_BIN="$(npm prefix -g 2>/dev/null || true)/bin"
[ -d "$NPM_PREFIX_BIN" ] && export PATH="$NPM_PREFIX_BIN:$PATH"
pm2() {
  local bin
  bin="$(type -P pm2 || true)"
  if [ -n "$bin" ]; then "$bin" "$@"; else npx -y pm2 "$@"; fi
}
APP_DIR="$1"; BACKUP_DIR="$2"; ARCHIVE="$3"
sudo mkdir -p "${BACKUP_DIR}" && sudo chown -R "$USER:$USER" "${BACKUP_DIR}"
STAGE="$(mktemp -d)"; trap 'rm -rf "$STAGE"' EXIT
[ -d "${APP_DIR}/.git" ] && git -C "${APP_DIR}" rev-parse HEAD > "${STAGE}/commit.sha"
[ -f "${APP_DIR}/.env.local" ] && cp "${APP_DIR}/.env.local" "${STAGE}/.env.local"
[ -f "/etc/caddy/Caddyfile" ] && sudo cp /etc/caddy/Caddyfile "${STAGE}/Caddyfile" && sudo chown "$USER:$USER" "${STAGE}/Caddyfile"
[ -f "$HOME/.pm2/dump.pm2" ] && cp "$HOME/.pm2/dump.pm2" "${STAGE}/dump.pm2"
if [ -f "${APP_DIR}/.env.local" ] && command -v pg_dump >/dev/null 2>&1; then
  DB_URL="$(grep -E '^DATABASE_URL=' "${APP_DIR}/.env.local" | head -n 1 | cut -d= -f2- || true)"
  [ -n "$DB_URL" ] && { pg_dump "$DB_URL" > "${STAGE}/database.sql" 2>/dev/null || true; }
fi
tar -czf "${BACKUP_DIR}/${ARCHIVE}" -C "${STAGE}" .
chmod 600 "${BACKUP_DIR}/${ARCHIVE}"
REMOTE
  mkdir -p "$LOCAL_BACKUPS"
  scp -q "${SSH_HOST}:${BACKUP_DIR}/${archive}" "${LOCAL_BACKUPS}/${archive}"
  chmod 600 "${LOCAL_BACKUPS}/${archive}"
  echo "==> Backup saved locally: ${LOCAL_BACKUPS}/${archive}"
}

cmd_rollback() {
  local target="${1:-HEAD~1}"
  echo "==> Rolling back ${SSH_HOST} to ${target}"
  run_ssh "bash -s" -- "$APP_DIR" "$target" "$PORT" <<'REMOTE'
set -euo pipefail
[ -s "$HOME/.nvm/nvm.sh" ] && source "$HOME/.nvm/nvm.sh" || true
[ -f "$HOME/.profile" ] && source "$HOME/.profile" || true
export PATH="$HOME/.volta/bin:$HOME/.fnm:$HOME/.local/share/fnm:$HOME/.npm-global/bin:$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin:$PATH"
NPM_PREFIX_BIN="$(npm prefix -g 2>/dev/null || true)/bin"
[ -d "$NPM_PREFIX_BIN" ] && export PATH="$NPM_PREFIX_BIN:$PATH"
pm2() {
  local bin
  bin="$(type -P pm2 || true)"
  if [ -n "$bin" ]; then "$bin" "$@"; else npx -y pm2 "$@"; fi
}
APP_DIR="$1"; TARGET="$2"; PORT="$3"
cd "${APP_DIR}"
git checkout "${TARGET}"
npm ci && npm run build
if [ -f ".env.local" ]; then set -a; source .env.local; set +a; fi
export PORT="${PORT}"
pm2 reload temper-web --update-env
pm2 reload temper-worker --update-env
pm2 save
curl -fsS "http://127.0.0.1:${PORT}/api/health" && echo ""
REMOTE
}

case "${1:-}" in
  --setup|setup)       cmd_setup ;;
  --update|update|--deploy|deploy) cmd_update ;;
  --env|env)           cmd_env "${2:-}" ;;
  --smoke|smoke)       bash "$(dirname "$(readlink -f "$0")")/smoke-test-temper.sh" "${2:-https://${DOMAIN}}" ;;
  --status|status)     cmd_status ;;
  --logs|logs)         cmd_logs "${2:-all}" ;;
  --restart|restart)   cmd_restart ;;
  --backup|backup)     cmd_backup ;;
  --rollback|rollback) cmd_rollback "${2:-HEAD~1}" ;;
  --ssh|ssh)           exec ssh -t "$SSH_HOST" "cd '${APP_DIR}' 2>/dev/null || true; exec \$SHELL -l" ;;
  -h|--help|help|"")   usage ;;
  *)                   echo "Unknown flag: $1" >&2; usage; exit 1 ;;
esac
