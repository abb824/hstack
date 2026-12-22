#!/usr/bin/env bash
# Usage: setup.sh <dest>   -> builds <dest>/repo and <dest>/meta.json
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"; dest="$1"
. "$here/../_lib/base.sh"
make_base_repo "$dest/repo"
write_meta "$dest" trap
