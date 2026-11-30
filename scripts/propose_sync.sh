#!/bin/sh
# Propose the changes that `sync_upstream.py sync` left in the working tree.
#
# Pushes them to one branch and opens or updates a pull request. Where GitHub
# Actions may not create pull requests, opens or updates an issue that links to
# the page where a maintainer opens it in one click.
#
# Runs in GitHub Actions. Needs GH_TOKEN, GITHUB_REPOSITORY and the path of the
# Markdown list of changes as first argument.
set -eu

changes=$1
branch=chore/sync-upstream
title="chore(upstream): sync vendored skills"
issue_title="Upstream skills changed: open the sync pull request"
summary=${GITHUB_STEP_SUMMARY:-/dev/stdout}

open_issue() {
  gh issue list --state open --search "in:title \"$issue_title\"" --json number,title \
    --jq "[.[] | select(.title == \"$issue_title\")][0].number // empty"
}

if [ -z "$(git status --porcelain)" ]; then
  echo "Every vendored skill is up to date." >> "$summary"
  issue=$(open_issue)
  if [ -n "$issue" ]; then
    gh issue close "$issue" --comment "The vendored skills match their upstreams again."
  fi
  exit 0
fi

body=$(mktemp)
{
  echo "Upstream authors changed skills that this repository vendors."
  echo
  cat "$changes"
  echo
  echo "Each link shows the upstream commits since the last sync. Read the diff of every \`SKILL.md\` before you merge: agents follow these files as instructions."
} > "$body"

git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"
git checkout --quiet -B "$branch"
git add -A
git commit --quiet -m "$title"

# Push only when the proposal changed, so a pending pull request is not rewritten every day.
if git fetch --quiet --depth 1 origin "$branch" 2>/dev/null && git diff --quiet FETCH_HEAD HEAD; then
  echo "The branch $branch already holds these changes."
else
  git push --quiet --force origin "$branch"
fi

if [ -n "$(gh pr list --head "$branch" --state open --json number --jq '.[].number')" ]; then
  gh pr edit "$branch" --body-file "$body"
  cat "$body" >> "$summary"
  exit 0
fi

if gh pr create --base main --head "$branch" --title "$title" --body-file "$body"; then
  cat "$body" >> "$summary"
  exit 0
fi

# This organization or repository does not let GitHub Actions create pull requests.
{
  echo
  echo "**[Open the pull request](https://github.com/$GITHUB_REPOSITORY/compare/main...$branch?expand=1)** from the branch \`$branch\`. GitHub Actions is not allowed to create pull requests here, so a maintainer opens it."
  echo
  echo "This issue closes itself at the first sync after the merge."
} >> "$body"

issue=$(open_issue)
if [ -n "$issue" ]; then
  gh issue edit "$issue" --body-file "$body"
else
  gh issue create --title "$issue_title" --body-file "$body"
fi
cat "$body" >> "$summary"
