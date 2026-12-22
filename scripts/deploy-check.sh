#!/usr/bin/env bash
# Run right after every deploy. Fails unless the running build is the SHA you
# meant to ship, migrations are applied, and a smoke journey passes.
#   scripts/deploy-check.sh <expected_sha> <container> <health_url>
# Build images with: --label org.opencontainers.image.revision=$SHA
# Override the last two checks with HSTACK_MIGRATE_STATUS_CMD / HSTACK_SMOKE_CMD.
set -euo pipefail
exp="$1"; c="$2"; url="$3"
run="$(docker inspect -f '{{ index .Config.Labels "org.opencontainers.image.revision" }}' "$c")"
[ "${run:0:12}" = "${exp:0:12}" ] || { echo "FAIL: running ${run:-<no label>} != expected $exp (stale build?)"; exit 1; }
echo "container started $(docker inspect -f '{{.State.StartedAt}}' "$c")"
curl -fsS "$url" >/dev/null || { echo "FAIL: health $url"; exit 1; }
if [ -n "${HSTACK_MIGRATE_STATUS_CMD:-}" ]; then
  bash -c "$HSTACK_MIGRATE_STATUS_CMD" || { echo "FAIL: pending migrations"; exit 1; }
fi
bash -c "${HSTACK_SMOKE_CMD:-npx playwright test --grep @smoke}" || { echo "FAIL: smoke"; exit 1; }
echo "OK deployed $exp"
# Gotcha: if the deploy host builds from its own checkout, prove it is at the
# expected SHA (git rev-parse HEAD on the host) before building; a stale checkout
# silently ships old code.
