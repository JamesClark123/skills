#!/usr/bin/env bash
# Exposes this repo's skills to Claude Code when it is mounted as a submodule at
# .claude/skills/shared/ in a consuming repo.
#
# Claude Code only discovers skills at .claude/skills/<name>/SKILL.md, so this script
# creates a relative symlink .claude/skills/<name> -> shared/<path-to-skill> for every
# skill in this repo. Run it from anywhere inside the consuming repo after adding or
# updating the submodule, and commit the resulting links. It is safe to run repeatedly:
# - existing links into shared/ are refreshed, and links to skills that no longer exist are removed;
# - a real directory (not a link) with the same name is left alone, so a repo can keep its own copy.
set -euo pipefail

skills_dir="$(git rev-parse --show-toplevel)/.claude/skills"
cd "$skills_dir"

if [ ! -d shared ]; then
  echo "no shared/ submodule in $skills_dir" >&2
  exit 1
fi

# Drop links into shared/ whose target is gone.
for link in *; do
  if [ -L "$link" ] && [[ "$(readlink "$link")" == shared/* ]] && [ ! -e "$link" ]; then
    rm "$link"
    echo "removed stale $link"
  fi
done

while IFS= read -r skill_md; do
  target="${skill_md%/SKILL.md}"
  name="$(basename "$target")"
  if [ -e "$name" ] && [ ! -L "$name" ]; then
    echo "skipped $name: a local skill with that name exists"
    continue
  fi
  ln -sfn "$target" "$name"
done < <(find shared/custom shared/third-party -mindepth 2 -name SKILL.md -not -path '*/node_modules/*' | sort)

echo "linked skills from $skills_dir/shared"
