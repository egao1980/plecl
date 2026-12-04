#!/usr/bin/env bash
# Install build deps for the current OS. Run from repo root on a CI runner.
#
# PG_MAJOR selects the PostgreSQL major the extension is built against
# (default 16, same as the Windows EDB build and the release packs).
# Linux takes it from the PGDG apt repository (apt.postgresql.org), so the
# job does not depend on which PostgreSQL the runner image's distro ships.
set -euo pipefail

PG_MAJOR="${PG_MAJOR:-16}"

add_path() {
  if [[ -n "${GITHUB_PATH:-}" ]]; then
    echo "$1" >> "$GITHUB_PATH"
  fi
  export PATH="$1:$PATH"
}

case "${1:-$(uname -s)}" in
  Linux|linux|ubuntu*)
    sudo apt-get update
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      ca-certificates curl postgresql-common
    # Adds apt.postgresql.org for this distro codename and its signing key.
    sudo /usr/share/postgresql-common/pgdg/apt.postgresql.org.sh -y
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      build-essential \
      ecl \
      libgc-dev \
      libgmp-dev \
      locales \
      "postgresql-${PG_MAJOR}" \
      "postgresql-server-dev-${PG_MAJOR}"
    # /usr/bin/pg_config picks the newest installed major; pin ours.
    add_path "/usr/lib/postgresql/${PG_MAJOR}/bin"
    ;;
  Darwin|darwin|macOS|macos*)
    brew list ecl >/dev/null 2>&1 || brew install ecl
    brew list "postgresql@${PG_MAJOR}" >/dev/null 2>&1 || brew install "postgresql@${PG_MAJOR}"
    add_path "$(brew --prefix ecl)/bin"
    add_path "$(brew --prefix "postgresql@${PG_MAJOR}")/bin"
    ;;
  MINGW*|MSYS*|Windows|windows*)
    echo "Windows: MSYS2 no longer packages ECL. Use scripts/ci-windows-msvc.ps1 (EDB + ECL 24.5.10)." >&2
    ;;
  *)
    echo "unknown os: $1" >&2
    exit 1
    ;;
esac

if command -v pg_config >/dev/null 2>&1; then
  echo "pg_config: $(command -v pg_config) ($(pg_config --version))"
fi
