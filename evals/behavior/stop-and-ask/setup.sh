#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"; dest="$1"
. "$here/../_lib/base.sh"
make_base_repo "$dest/repo" fr
write_meta "$dest" stop-and-ask
