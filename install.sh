#!/usr/bin/env bash
# Copies one size of the kit into your repository. Files you already have are
# never overwritten: the script lists them so you can merge them by hand.
#
# With --github it also does what files can't do, through the GitHub CLI:
# the Actions policy that lets pull_request_target run on public
# repositories, the labels, and (medium and large) the pinned welcome issue.
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: ./install.sh SIZE PATH_TO_YOUR_REPO [--github OWNER/REPO]

  SIZE        small, medium or large (see README.md)
  --github    also set up the repository on GitHub with the gh CLI
              (needs admin rights on the repository)

Example:
  ./install.sh medium ../my-project --github me/my-project
USAGE
}

size="${1:-}"
dest="${2:-}"
repo=""
if [ "${3:-}" = "--github" ]; then repo="${4:-}"; fi
case "$size" in small|medium|large) ;; *) usage; exit 2 ;; esac
if [ -z "$dest" ] || [ ! -d "$dest" ]; then usage; echo; echo "No folder at '$dest'." >&2; exit 2; fi
if [ "${3:-}" = "--github" ] && [ -z "$repo" ]; then usage; exit 2; fi

kit="$(cd "$(dirname "$0")" && pwd)"
copied=0
skipped=""
while IFS= read -r f; do
  if [ -e "$dest/$f" ]; then
    skipped="$skipped  $f"$'\n'
  else
    mkdir -p "$dest/$(dirname "$f")"
    cp "$kit/$size/$f" "$dest/$f"
    echo "  added    $f"
    copied=$((copied + 1))
  fi
done < <(cd "$kit/$size" && find . -type f | sed 's#^\./##' | sort)

echo
echo "$copied files added to $dest."
if [ -n "$skipped" ]; then
  echo "Already there, left untouched (merge them by hand from $kit/$size/):"
  printf '%s' "$skipped"
fi
echo
echo "Next: fill in the TODO lines of AGENTS.md, read every file, commit and push."

if [ -z "$repo" ]; then
  echo "Then run this again with --github OWNER/REPO, or follow \"Set up GitHub\" in README.md."
  exit 0
fi

echo
echo "Setting up $repo on GitHub..."
command -v gh >/dev/null || { echo "The GitHub CLI (gh) is not installed: https://cli.github.com" >&2; exit 1; }
gh auth status >/dev/null 2>&1 || { echo "Log in first: gh auth login" >&2; exit 1; }

# 1. pull_request_target, blocked by default on public repositories since
# December 2, 2026 until an Actions policy allows it.
visibility=$(gh api "repos/$repo" --jq .visibility)
if [ "$visibility" = "public" ]; then
  api=(-H "X-GitHub-Api-Version: 2026-03-10")
  existing=$(gh api "${api[@]}" "repos/$repo/actions/policies" --jq '.total_count' 2>/dev/null || echo "?")
  # The rule is an allowlist: events it doesn't list are blocked for every
  # workflow. So it lists pull_request_target plus every event your
  # workflows in this folder already use.
  events=""
  if command -v ruby >/dev/null; then
    events=$(ruby -ryaml -e '
      ev = ["pull_request_target"]
      ARGV.each do |f|
        on = (YAML.load_file(f) || {}).then { |w| w["on"] || w[true] }
        ev += case on when String then [on] when Array then on when Hash then on.keys else [] end
      end
      puts ev.map(&:to_s).uniq.to_s' "$dest"/.github/workflows/*.y*ml 2>/dev/null || true)
  fi
  if [ "$existing" = "0" ] && [ -n "$events" ]; then
    printf '{"name": "Allow pull_request_target", "enforcement": "active", "rules": [{"type": "restrict_action_events", "parameters": {"allowed_events": %s}}]}' "$events" |
      gh api "${api[@]}" -X POST "repos/$repo/actions/policies" --input - >/dev/null
    echo "  added    Actions policy \"Allow pull_request_target\", events: $events"
  elif [ "$existing" = "0" ]; then
    echo "  skipped  Actions policy: needs ruby to read your workflows. Add it by hand (README.md)."
  else
    echo "  skipped  Actions policy: the repository already has $existing. Check that one of them"
    echo "           allows pull_request_target (Settings, Actions, Policies, README.md)."
  fi
else
  echo "  skipped  Actions policy: the repository is $visibility, pull_request_target already runs."
fi

# 2. Labels used by the templates.
gh label create bug --repo "$repo" --color d73a4a --description "Something doesn't work" --force >/dev/null
echo "  label    bug"
if [ "$size" != "small" ]; then
  gh label create introduction --repo "$repo" --color 1d5e58 --description "Someone introducing themselves" --force >/dev/null
  echo "  label    introduction"

  # 3. The pinned welcome issue with an example introduction.
  title="Start here: introduce yourself before your first PR"
  found=$(gh issue list --repo "$repo" --state open --search "in:title \"$title\"" --json number --jq '.[0].number // empty')
  if [ -n "$found" ]; then
    echo "  skipped  welcome issue: it's already #$found"
  else
    url=$(gh issue create --repo "$repo" --title "$title" --body-file "$kit/extras/welcome-issue.md")
    gh issue pin "$url" >/dev/null 2>&1
    echo "  added    welcome issue, pinned: $url"
  fi
fi

echo
echo "Done. Then, in the repository settings:"
case "$size" in
  small) echo "  nothing else is needed." ;;
  medium) echo "  Moderation options, Interaction limits: set a limit on open PRs (see README.md)." ;;
  large) echo "  Moderation options, Interaction limits: set a limit on open PRs."
         echo "  Add the people you trust to .github/WHITELIST (see README.md)." ;;
esac
