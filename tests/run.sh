#!/usr/bin/env bash
# Tests for the kit, no GitHub needed: the logic of every Action runs against
# a fake gh (tests/bin/gh), and the folders are checked for consistency.
# Needs bash, ruby, perl and jq. Run it from anywhere: tests/run.sh
set -uo pipefail
cd "$(dirname "$0")/.."
root=$(pwd)
pass=0 fail=0
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

ok()  { pass=$((pass + 1)); }
bad() { fail=$((fail + 1)); printf 'FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '%s\n' "$2" | sed 's/^/     /'; }

key() { printf '%s' "$1" | tr -c 'A-Za-z0-9\n' '_'; }

# fixture PATH [QUERY] CONTENT
fixture() {
  if [ $# -eq 3 ]; then printf '%s' "$3" > "$work/fx/$(key "$1?q=$2")"
  else printf '%s' "$2" > "$work/fx/$(key "$1")"; fi
}

reset() { rm -rf "$work/fx" "$work/log"; mkdir -p "$work/fx"; : > "$work/log"; }

# check NAME WORKFLOW EXPECTED_EXIT EXPECTED_LOG [VAR=value ...]
# EXPECTED_LOG is a Perl regex on the whole log, or "-" for an empty log.
check() {
  local name="$1" wf="$2" want_code="$3" want_log="$4"; shift 4
  local script code log
  script=$(ruby tests/step.rb "$wf") || { bad "$name" "cannot read $wf"; return; }
  env -i PATH="$root/tests/bin:$PATH" HOME="$work" GH_LOG="$work/log" GH_FIXTURES="$work/fx" \
    REPO=owner/repo PR=7 AUTHOR=alice AUTHOR_TYPE=User ASSOCIATION=NONE "$@" \
    bash --noprofile --norc -eo pipefail -c "$script" > "$work/out" 2>&1
  code=$?
  log=$(cat "$work/log")
  if [ "$code" != "$want_code" ]; then bad "$name" "exit $code, expected $want_code. Output:
$(cat "$work/out")
Log: $log"; return; fi
  if [ "$want_log" = "-" ]; then
    [ -z "$log" ] && ok || bad "$name" "expected no action, got: $log"
  else
    LOG="$log" WANT="$want_log" perl -e 'exit !($ENV{LOG} =~ /$ENV{WANT}/s)' && ok || bad "$name" "log does not match /$want_log/: $log"
  fi
}

# --- PR checklist -----------------------------------------------------------
wf=small/.github/workflows/pr-checklist.yml
good_body=$(cat <<'B'
## What changes and why

Fixes #1.

## How you tested it

dart test

## AI tools

<!-- comment -->
Claude Code wrote the first draft of the test, I rewrote it.

## Checklist

- [x] I have read CONTRIBUTING.md
- [x] I am human, I swear
B
)
reset; check "checklist: everything in place" $wf 0 - TITLE="Fix the example" BODY="$good_body"
reset; check "checklist: box not ticked" $wf 0 '^close: Closed automatically: the box "I am human, I swear" is not ticked\. See' \
  TITLE="Fix" BODY="${good_body/- \[x\] I am human/- [ ] I am human}"
reset; check "checklist: [agent] in the title wins and is the only reason" $wf 0 '^close: Closed automatically: the title says an AI agent opened it\. See CONTRIBUTING\.md\.\n?$' \
  TITLE="[agent] Fix" BODY="${good_body/- \[x\] I am human/- [ ] I am human}"
reset; check "checklist: CRLF line endings" $wf 0 - TITLE="Fix" BODY="$(printf '%s' "$good_body" | sed 's/$/\r/')"
reset; check "checklist: [X] and * bullets" $wf 0 - TITLE="Fix" BODY="$(printf '%s' "$good_body" | sed 's/- \[x\] I am human/* [X] I am human/')"
reset; check "checklist: box ticked only inside a comment" $wf 0 'not ticked' \
  TITLE="Fix" BODY="${good_body/- \[x\] I am human, I swear/<!-- - [x] I am human, I swear -->}"
reset; check "checklist: AI section with only a comment" $wf 0 'the "AI tools" section is empty' \
  TITLE="Fix" BODY="${good_body/Claude Code wrote the first draft of the test, I rewrote it./}"
reset; check "checklist: AI section says None" $wf 0 - TITLE="Fix" BODY="${good_body/Claude Code wrote the first draft of the test, I rewrote it./None}"
reset; check "checklist: no template at all" $wf 0 'not ticked; the "AI tools" section is missing' TITLE="Fix" BODY="I fixed it."
reset; check "checklist: empty description" $wf 0 'not ticked' TITLE="Fix" BODY=""
reset; check "checklist: two required boxes, one missing" $wf 0 'the box "I have tested this change" is not ticked' \
  TITLE="Fix" BODY="$good_body" REQUIRED_BOXES="I am human, I swear
I have tested this change"
reset; check "checklist: AI section check turned off" $wf 0 - TITLE="Fix" BODY="- [x] I am human, I swear" AI_SECTION=""
reset; check "checklist: collaborator is skipped" $wf 0 - TITLE="[agent] x" BODY="" ASSOCIATION=COLLABORATOR
reset; check "checklist: Dependabot is skipped" $wf 0 - TITLE="Bump x" BODY="" AUTHOR_TYPE=Bot
reset; check "checklist: fail mode fails and does not close" $wf 1 - TITLE="Fix" BODY="" ON_FAILURE=fail
reset; check "checklist: quotes and \$() in the title are just text" $wf 0 - TITLE='Fix "$(touch /tmp/x)" `id`' BODY="$good_body"

# --- Whitelist ----------------------------------------------------------------
wf=large/.github/workflows/whitelist.yml
list=$'# Who can open PRs\nbob\n@Alice   # since 2026\n'
reset; fixture repos/owner/repo/contents/.github/WHITELIST "$list"
check "whitelist: listed, any case, with @ and a comment" $wf 0 - AUTHOR=alice
reset; fixture repos/owner/repo/contents/.github/WHITELIST "$list"
check "whitelist: not listed" $wf 0 '^close: Closed automatically: mallory is not in the whitelist yet\.' AUTHOR=mallory
reset; fixture repos/owner/repo/contents/.github/WHITELIST "$list"
check "whitelist: a name inside a comment does not count" $wf 0 'close:' AUTHOR=since
reset; check "whitelist: no WHITELIST file closes" $wf 0 'close:' AUTHOR=alice
reset; check "whitelist: member is skipped" $wf 0 - ASSOCIATION=MEMBER
reset; check "whitelist: bot is skipped" $wf 0 - AUTHOR=renovate AUTHOR_TYPE=Bot

# --- Sign-off -----------------------------------------------------------------
wf=large/.github/workflows/sign-off.yml
commit() { # SHA PARENTS EMAIL MESSAGE
  fixture "repos/owner/repo/commits/$1" "$(jq -n --arg e "$3" --arg m "$4" --argjson p "$2" '{parents: [range($p)] , commit: {author: {email: $e}, message: $m}}')"
}
reset; fixture repos/owner/repo/pulls/7/commits '[{"sha":"aaaaaaa111"}]'
commit aaaaaaa111 1 alice@example.com $'Fix the example\n\nSigned-off-by: Alice Doe <alice@example.com>'
check "sign-off: signed" $wf 0 -
reset; fixture repos/owner/repo/pulls/7/commits '[{"sha":"aaaaaaa111"}]'
commit aaaaaaa111 1 Alice@Example.com $'Fix\r\n\r\nSigned-off-by: Alice Doe <alice@example.com>\r\n'
check "sign-off: email case and CRLF" $wf 0 -
reset; fixture repos/owner/repo/pulls/7/commits '[{"sha":"aaaaaaa111"},{"sha":"bbbbbbb222"}]'
commit aaaaaaa111 1 alice@example.com $'Fix\n\nSigned-off-by: Alice Doe <alice@example.com>'
commit bbbbbbb222 1 alice@example.com $'Oops'
check "sign-off: one commit not signed" $wf 0 '^close: Closed automatically: these commits are not signed off: bbbbbbb\.' 
reset; fixture repos/owner/repo/pulls/7/commits '[{"sha":"aaaaaaa111"}]'
commit aaaaaaa111 1 bot@example.com $'Fix\n\nSigned-off-by: Alice Doe <alice@example.com>'
check "sign-off: signed with someone else's email" $wf 0 'close:'
reset; fixture repos/owner/repo/pulls/7/commits '[{"sha":"aaaaaaa111"}]'
commit aaaaaaa111 1 a.b@example.com $'Fix\n\nSigned-off-by: A <aXb@example.com>'
check "sign-off: dots in the email are not wildcards" $wf 0 'close:'
reset; fixture repos/owner/repo/pulls/7/commits '[{"sha":"aaaaaaa111"},{"sha":"ccccccc333"}]'
commit aaaaaaa111 1 alice@example.com $'Fix\n\nSigned-off-by: Alice Doe <alice@example.com>'
commit ccccccc333 2 noreply@github.com $'Merge branch main into fix'
check "sign-off: merge commits are skipped" $wf 0 -
reset; check "sign-off: bot is skipped" $wf 0 - AUTHOR_TYPE=Bot

# --- Introduction -------------------------------------------------------------
wf=medium/.github/workflows/introduction.yml
reset; fixture search/issues "repo:owner/repo is:issue author:alice" '{"total_count": 1}'
check "introduction: already introduced" $wf 0 -
reset; fixture search/issues "repo:owner/repo is:issue author:alice" '{"total_count": 0}'
check "introduction: comments by default" $wf 0 '^comment: Thanks for the PR, @alice!'
reset; fixture search/issues "repo:owner/repo is:issue author:alice" '{"total_count": 0}'
check "introduction: close mode" $wf 0 '^close: Closed automatically\. Thanks' ON_FAILURE=close
reset; check "introduction: people with a merged PR are skipped" $wf 0 - ASSOCIATION=CONTRIBUTOR

# --- Contributor checks (extras) ----------------------------------------------
wf=extras/contributor-checks.yml
now=$(date -u +%s)
user() { fixture users/alice "{\"created_at\": \"$(perl -MPOSIX -e "print strftime('%Y-%m-%dT%H:%M:%SZ', gmtime($now - $1 * 86400))")\"}"; }
reset; user 3; fixture search/issues "repo:owner/repo is:pr is:open author:alice" '{"total_count": 1}'
check "contributor checks: new account" $wf 0 'the account is 3 days old, at least 30 are required'
reset; user 400; fixture search/issues "repo:owner/repo is:pr is:open author:alice" '{"total_count": 3}'
check "contributor checks: too many open PRs" $wf 0 'you already have 2 other open PRs'
reset; user 400; fixture search/issues "repo:owner/repo is:pr is:open author:alice" '{"total_count": 1}'
check "contributor checks: all fine" $wf 0 -

# --- The folders --------------------------------------------------------------
# Every size is complete on its own: what small has, medium and large have too,
# identical, unless the bigger size replaces it on purpose.
replaced="CONTRIBUTING.md"
for size in medium large; do
  smaller=$([ $size = medium ] && echo small || echo medium)
  while IFS= read -r f; do
    case " $replaced " in *" $f "*) continue ;; esac
    if [ ! -f "$size/$f" ]; then bad "folders: $size is missing $f (it is in $smaller)"
    elif ! cmp -s "$smaller/$f" "$size/$f"; then bad "folders: $size/$f differs from $smaller/$f"
    else ok; fi
  done < <(cd "$smaller" && find . -type f | sed 's#^\./##' | grep -v -e '^\.github/workflows/introduction\.yml$')
done

# Every file a document points to exists in the same folder.
for size in small medium large; do
  while IFS= read -r ref; do
    if [ -e "$size/$ref" ]; then ok; else bad "folders: $size mentions $ref, which is not there"; fi
  done < <(cd "$size" && grep -rhoE '`[A-Za-z0-9_./-]+\.(md|yml|txt)`|`\.github/[A-Z_]+`' --include='*.md' --include='*.yml' . | tr -d '`' | grep -v '^\./' | sort -u | grep -vE '^(\.github/workflows/[a-z-]+\.yml)$' || true)
  for wf in "$size"/.github/workflows/*.yml; do
    ruby -ryaml -e 'YAML.load_file(ARGV[0])' "$wf" && ok || bad "yaml: $wf does not parse"
  done
done
for f in $(find small medium large extras -name '*.yml'); do
  ruby -ryaml -e 'YAML.load_file(ARGV[0])' "$f" >/dev/null 2>&1 && ok || bad "yaml: $f does not parse"
done

printf '%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
