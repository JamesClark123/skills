#!/usr/bin/env bash
# Re-applies our local changes to vendored third-party skills.
# Run from the repo root after every third-party update; it is safe to run more than once.
set -euo pipefail

cd "$(dirname "$0")"

# Replace the `description:` line in a SKILL.md frontmatter.
set_description() {
  local file="$1" description="$2"
  DESCRIPTION="$description" python3 - "$file" <<'EOF'
import os, re, sys
path = sys.argv[1]
text = open(path).read()
line = "description: " + repr(os.environ["DESCRIPTION"]).replace("'", '"')
new, count = re.subn(r"^description:.*$", lambda _: line, text, count=1, flags=re.M)
if count != 1:
    sys.exit(f"no description line in {path}")
open(path, "w").write(new)
EOF
}

# UI/UX Pro Max auto-activates on any frontend request and overlaps with Impeccable.
# Narrow it to Phase 1 (design-system setup); see custom/design-workflow.
set_description ui-ux-pro-max/ui-ux-pro-max/SKILL.md \
  "Phase 1 design-system discovery only (see the design-workflow skill): search product-matched styles, color palettes, font pairings, UX guidelines and stack rules, and generate design-system/<project>/MASTER.md at the start of a new UI project, or when the user explicitly asks for UI/UX Pro Max. Do not use for building, editing, critiquing, auditing or polishing UI; that is the impeccable skill."

echo "overrides applied"
