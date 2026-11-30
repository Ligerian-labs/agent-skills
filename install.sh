#!/bin/sh
# Install the skills of this repository into an agent's skills folder.
#
#   ./install.sh                         every skill, copied to ~/.claude/skills
#   ./install.sh --to ~/.codex/skills    another agent's folder
#   ./install.sh --link                  link instead of copy, so `git pull` updates them
#   ./install.sh grilling unslop         only these skills
#   ./install.sh --force                 replace a skill that is already installed
set -eu

here=$(cd "$(dirname "$0")" && pwd)
target="$HOME/.claude/skills"
mode="copy"
force=no
wanted=""

while [ $# -gt 0 ]; do
  case "$1" in
    --to)
      [ $# -ge 2 ] || { echo "error: --to needs a folder" >&2; exit 2; }
      target=$2
      shift 2
      ;;
    --link) mode="link"; shift ;;
    --force) force=yes; shift ;;
    -h|--help) sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    -*) echo "error: unknown option $1" >&2; exit 2 ;;
    *) wanted="$wanted $1"; shift ;;
  esac
done

if [ -z "$wanted" ]; then
  for folder in "$here"/skills/*/; do
    wanted="$wanted $(basename "$folder")"
  done
fi

for name in $wanted; do
  if [ ! -f "$here/skills/$name/SKILL.md" ]; then
    echo "error: no skill named $name in this repository" >&2
    exit 2
  fi
done

mkdir -p "$target"
installed=0
skipped=0
for name in $wanted; do
  destination="$target/$name"
  if [ -e "$destination" ] || [ -L "$destination" ]; then
    if [ "$force" != yes ]; then
      echo "skipped $name: $destination exists (use --force to replace it)"
      skipped=$((skipped + 1))
      continue
    fi
    rm -rf "$destination"
  fi
  if [ "$mode" = link ]; then
    ln -s "$here/skills/$name" "$destination"
  else
    cp -R "$here/skills/$name" "$destination"
  fi
  echo "installed $name"
  installed=$((installed + 1))
done

echo "$installed installed, $skipped skipped, in $target"
