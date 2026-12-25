# syntax=docker/dockerfile:1
ARG UPSTREAM_IMAGE=nousresearch/hermes-agent
FROM ${UPSTREAM_IMAGE}

# Remove only the unsupported extra; fail closed if upstream metadata changes.
RUN --network=none /opt/hermes/.venv/bin/python - <<'PY'
import json
from pathlib import Path

path = Path('/opt/hermes/tools/facts.json')
facts = json.loads(path.read_text())
extras = facts['packages']['venv']['extras']
if extras.count('neutts') != 1:
    raise SystemExit('Expected exactly one neutts entry in the image facts')
extras.remove('neutts')
path.write_text(json.dumps(facts, indent=2) + '\n')
PY
