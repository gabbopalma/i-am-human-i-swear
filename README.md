# I'm human, I swear: the kit

Ready-to-copy files that help open source maintainers deal with AI-generated
PRs nobody has checked ("AI slop"), without closing the door on the people
who use AI well. AI policy, instructions for coding agents, templates and
GitHub Actions, in three sizes.

They come from the talk "Sono umano, giuro" ("I'm human, I swear", DevFest
Bari, December 12, 2026), where an AI agent tried to get a PR past these
same checks, live. They cost nothing: text files and GitHub Actions, no
external service, no token to create.

The slides of the talk, in Italian, are in
[`slides/sono-umano-giuro-devfest-bari-2026.pdf`](slides/sono-umano-giuro-devfest-bari-2026.pdf).

## Pick your size

Each folder is complete: copy one, not all three. Bigger sizes contain
everything in the smaller ones.

| Size | For | What it adds | Who else it stops |
|---|---|---|---|
| `small/` | A few PRs a month, you read them all | AI policy, `AGENTS.md`, PR template with the "I am human, I swear" box and an "AI tools" section, a check that closes PRs that skip them, bug report form, `SECURITY.md` | People who don't use the template |
| `medium/` | PRs every week, few maintainers | An "Introduce yourself" issue form, a pinned example, a bot that asks newcomers to introduce themselves, a limit on open PRs (a GitHub setting) | Nobody: it only asks. Set it to close PRs if you need to |
| `large/` | Thousands of PRs a year | A whitelist: only people who introduced themselves can open PRs. Every commit signed off by a person (DCO) | Everyone's first PR, even a good one: they introduce themselves first |

Start with the size you need today, and keep the next one ready for when the
queue grows.

## Install

```bash
git clone https://github.com/gabbopalma/i-am-human-i-swear
./i-am-human-i-swear/install.sh medium path/to/your-repo --github you/your-repo
```

The script copies the files that are missing and never overwrites yours: it
lists the ones you already have, to merge by hand. With `--github` it also
sets up the repository with the [GitHub CLI](https://cli.github.com) (admin
rights needed): the Actions policy below, the labels and, for medium and
large, the pinned welcome issue.

Then:

1. Fill in the `TODO` lines of `AGENTS.md` (how to build and test your
   project) and read every file: change what doesn't fit your project.
2. Commit and push to the default branch.
3. Medium and large: set the limit on open PRs (below).
4. Large: add the people you trust to `.github/WHITELIST`.
5. Try it: open a PR from another account without ticking the box. It should
   be closed within a minute. In the Actions tab the run must end in success,
   not in "Startup failure".

Without the script: copy the folder with `cp -R small/. your-repo/` and do the
GitHub part by hand.

## Set up GitHub

### Allow `pull_request_target` (public repositories)

All the Actions of the kit run on `pull_request_target`. Since December 2,
2026 GitHub blocks that event on public repositories until an Actions policy
allows it ([changelog](https://github.blog/changelog/2026-12-02-github-actions-will-block-pull-request-target-by-default-in-affected-public-repo/)).
Without it the Actions don't start and every PR gets through.

Settings, Actions, Policies, new policy, rule "Restrict events", and tick
`pull_request_target`. **The rule is an allowlist:** events you don't tick are
blocked for every workflow of the repository, so also tick the ones your
other workflows use (`push`, `pull_request`, ...). `install.sh` reads your
workflows and does this for you. Private repositories are not affected.

### Settings, no code

- **Limit on open PRs** (medium and large). Settings, Moderation options,
  Interaction limits, "Pull request limits": how many PRs a person without
  write access can have open at once. You can exempt accounts older than some
  days, or people who already had PRs merged. Public repositories only.
- **Only collaborators can open PRs** (the closed door). Settings, General,
  Features, under Pull requests. Unticking Pull requests turns them off.
- **Private vulnerability reporting**, used by `SECURITY.md`: turn on
  "Private vulnerability reporting" in the security section of the settings.

## What's inside

### Every size

- `AI_POLICY.md`: AI tools are allowed, on four rules. Understand what you
  send. Say that you used AI, in the PR. Write to people yourself. A person
  opens the PR, not an agent. With what's fine, what isn't, why, and what
  happens otherwise.
- `AGENTS.md`: the same rules, written for coding agents, which read it before
  they start working ([agents.md](https://agents.md)). Don't open issues or
  PRs on your own, never pretend to be a person, never sign off. Plus a section
  to fill in about your project: agents that don't have to guess make better
  PRs.
- `CONTRIBUTING.md`: how to contribute, short.
- `SECURITY.md`: private reports only, and AI-generated reports must be
  reproduced by a person.
- `.github/PULL_REQUEST_TEMPLATE.md`: what and why, how you tested it, "AI
  tools", and the checklist with "I am human, I swear". A hidden comment asks
  agents to leave that box empty and put `[agent]` in the title: honest agents
  do (we saw it live), and the check closes their PR.
- `.github/ISSUE_TEMPLATE/bug_report.yml`: a bug report form that asks, without
  judging, whether AI helped write it.
- `.github/workflows/pr-checklist.yml`: closes the PR if "I am human, I swear"
  is not ticked, if the "AI tools" section is empty, or if the title has
  `[agent]`. The comment says why and what to do.

### Medium adds

- `.github/ISSUE_TEMPLATE/introduce-yourself.yml`: who you are, how you use the
  project, what you'd change, and who is writing (you, you with AI, an agent).
- `.github/workflows/introduction.yml`: when someone opens their first PR
  without having opened any issue, it asks them, kindly, to introduce
  themselves. Set `ON_FAILURE: close` to close the PR instead.
- The pinned welcome issue, `extras/welcome-issue.md`, with an example
  introduction (created by `install.sh --github`).
- `CONTRIBUTING.md` asks newcomers to introduce themselves first.

### Large adds

- `.github/WHITELIST` and `.github/workflows/whitelist.yml`: closes PRs from
  accounts that are not on the list. The list is read from the default branch,
  never from the PR. Add people after they introduce themselves.
- `.github/workflows/sign-off.yml`: closes PRs with commits that lack a
  `Signed-off-by` line with the email of their author: the
  [Developer Certificate of Origin](https://developercertificate.org), as in
  the Linux kernel, where AI agents must not add it, because only a person can
  certify it ([kernel docs](https://docs.kernel.org/process/coding-assistants.html)).
- `CONTRIBUTING.md` explains the list and the sign-off, and how to fix a
  missing one.
- No introduction bot: the whitelist already does that job.

### `extras/`

- `contributor-checks.yml`: an alternative to the whitelist. Closes PRs from
  accounts younger than 30 days or with other open PRs. GitHub's PR limits
  now cover part of it without code.
- `welcome-issue.md`: the text of the pinned welcome issue.

## Customize

Every Action has its options at the top of the step, under `env:`.

- `REQUIRED_BOXES` (pr-checklist): the boxes that must be ticked, one per
  line, written as in the template.
- `AI_SECTION` (pr-checklist): the heading of the AI section. Empty to skip
  that check.
- `ON_FAILURE`: `close` closes the PR with a comment. In pr-checklist, `fail`
  leaves it open and fails the check: pair it with a ruleset that requires the
  check, if you prefer PRs to stay open until they're fixed.
- Prefer a ready-made tool? [Vouch](https://github.com/mitchellh/vouch)
  (used by Ghostty) is a whitelist with commands to vouch for people from an
  issue comment, and the [DCO app](https://github.com/dcoapp/app) checks
  sign-offs as a status check.

Every check skips the repository's owners, members and collaborators, and bots
such as Dependabot and Renovate.

## Security

`pull_request_target` runs with the permissions of your repository. That's
why GitHub now blocks it by default: a workflow that checks out and runs the
code of a PR from a fork would run a stranger's code with your permissions.

These Actions never check out or run anything from the PR. They read the
title, the description, the author and the commits through the API, passed as
environment variables, never pasted into the script. If you change them,
keep it that way: no `actions/checkout` of the PR branch.

## Tests

```bash
tests/run.sh
```

Runs the logic of every Action against a fake `gh`: ticked and unticked
boxes, Windows line endings, boxes ticked inside comments, empty AI sections,
whitelists with comments and capital letters, unsigned and merge commits,
bots and collaborators, and checks that the three folders agree with each
other. It also runs on every push. It needs bash, ruby, perl and jq.

## How other projects do it

The kit follows what these projects ask, as of December 2026:

- **Disclose AI use in the PR**, not only in commits:
  [LLVM](https://llvm.org/docs/AIToolPolicy.html),
  [Kubernetes](https://github.com/kubernetes/community/blob/master/contributors/guide/contributing.md#ai-guidance),
  [Node.js](https://github.com/nodejs/node/blob/main/doc/contributing/ai-guidelines.md),
  [Ghostty](https://github.com/ghostty-org/ghostty/blob/main/AI_POLICY.md),
  [scikit-learn](https://github.com/scikit-learn/scikit-learn/blob/main/.github/PULL_REQUEST_TEMPLATE.md).
- **A person answers for every line, and writes to people themselves:**
  [LLVM](https://llvm.org/docs/AIToolPolicy.html),
  [QEMU](https://github.com/qemu/qemu/blob/master/docs/devel/llm-usage.rst),
  [Mesa](https://docs.mesa3d.org/submittingpatches.html),
  [Jellyfin](https://jellyfin.org/docs/general/contributing/llm-policies/).
- **No AI as co-author** of commits:
  [Kubernetes](https://github.com/kubernetes/community/blob/master/contributors/guide/contributing.md#ai-guidance),
  [Mesa](https://docs.mesa3d.org/submittingpatches.html).
  If you want a commit trailer too, projects don't agree on one yet:
  `Assisted-by:` (LLVM, Mesa), `AI-used-for:` (QEMU), `Generated-by:`
  ([Apache](https://www.apache.org/legal/generative-tooling.html)).
- **No agents acting alone:** [Node.js](https://github.com/nodejs/node/blob/main/AGENTS.md),
  [Ghostty](https://github.com/ghostty-org/ghostty/blob/main/AGENTS.md),
  [matplotlib](https://matplotlib.org/devdocs/devel/contribute.html#use-of-generative-ai).
- **Only known contributors can open PRs:** Ghostty with
  [Vouch](https://github.com/mitchellh/vouch),
  [tldraw](https://github.com/tldraw/tldraw/issues/7695) with collaborators
  only.
- **Unverified AI security reports:** [curl](https://daniel.haxx.se/blog/2026/01/26/the-end-of-the-curl-bug-bounty/)
  ended its bug bounty over them.
- Some ban AI contributions outright:
  [Zig](https://ziglang.org/code-of-conduct/),
  [Gentoo](https://wiki.gentoo.org/wiki/Project:Council/AI_policy),
  [Servo](https://book.servo.org/policy/ai-usage.html). If that's your choice,
  rewrite `AI_POLICY.md`: the templates and Actions work the same.

A longer list: [open-source-ai-contribution-policies](https://github.com/melissawm/open-source-ai-contribution-policies).

## License

MIT, see `LICENSE`.
