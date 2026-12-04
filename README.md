# I'm human, I swear: the kit

The defenses from the talk "Sono umano, giuro" ("I'm human, I swear", DevFest Bari, December 12, 2026), ready to copy into your GitHub repository. They are the same ones used in the live demo, where an AI agent tried to open a PR. They cost nothing: text files and GitHub Actions.

## Pick by how many PRs you get

| Project | Turn on today | Folder |
|---|---|---|
| small | PR template, AI policy | `small/` |
| medium | introduction issue, limit on open PRs | `medium/` plus one setting |
| large | whitelist, automated checks | `large/` plus one setting |

Sizes add up: a large project usually keeps the medium and small defenses too. And keep the next size up ready for when the queue grows.

## How to turn it on

1. Copy the contents of the folder into your repository, `.github/` included:

   ```bash
   cp -R kit/small/. your-repo/
   ```

2. Read the files and change what doesn't fit your project.
3. On a public repository, allow `pull_request_target` (see below). Without it the Actions don't start.
4. Commit to the default branch. The Actions apply from the next PR.
5. Try it: open a PR from another account and see what happens. In the Actions tab the run should end in success, not in "Startup failure".

### Allow `pull_request_target`

Since December 2, 2026 GitHub blocks `pull_request_target` on public repositories by default, until an Actions policy allows it. All the Actions in this kit use it, so you need one:

- Settings, Actions, Policies, new policy. Add a "Restrict events" rule and allow `pull_request_target`.
- That rule is an allowlist: events you don't list are blocked. Add every event your other workflows use too, for example `push` and `pull_request`.

Or with the GitHub CLI, from an account with admin rights on the repository:

```bash
gh api -X POST repos/OWNER/REPO/actions/policies --input - <<'EOF'
{"name": "Allow pull_request_target", "enforcement": "active",
 "rules": [{"type": "restrict_action_events", "parameters": {"allowed_events":
   ["pull_request_target", "pull_request", "push", "issues", "issue_comment", "workflow_dispatch"]}}]}
EOF
```

Private repositories are not affected. More in GitHub's docs: [Securely using pull_request_target](https://docs.github.com/en/actions/reference/security/securely-using-pull_request_target).

## What's inside

Every defense also stops people acting in good faith. Each section says who.

### `small/`

- `.github/PULL_REQUEST_TEMPLATE.md`: the "I am human, I swear" checkbox, plus a hidden comment asking agents to leave it unticked and to put `[agent]` in the title.
- `.github/workflows/pr-checklist.yml`: closes the PR if the box is unticked or the title contains `[agent]`. Without this Action the comment is only a request, and a request can be ignored.
- `AI_POLICY.md`: AI tools are allowed, on three conditions.
- `AGENTS.md`: the same rules, written for agents. Agents read the repository files before they start working.

It also stops anyone who forgets to tick the box.

### `medium/`

- `.github/ISSUE_TEMPLATE/introduce-yourself.yml`: an issue form to introduce yourself before your first PR.
- `CONTRIBUTING.md`: asks newcomers to use it.
- **One setting, no code:** Settings, Moderation options, Interaction limits, "Pull request limits": the maximum number of open PRs for users without write access (GitHub, June 2026). Public repositories only. By default drafts don't count. You can also exempt accounts older than a number of days, or people who already had PRs merged.

It also stops anyone who just wants to fix a typo and doesn't feel like introducing themselves.

### `large/`

- `.github/WHITELIST` and `.github/workflows/whitelist.yml`: close PRs from accounts that are not on the list and don't collaborate on the repository. The list is read from the default branch, never from the PR.
- `.github/workflows/contributor-checks.yml`: closes the PR if the account is less than 30 days old or already has another open PR. Both numbers are at the top of the file.
- `CONTRIBUTING.md`: explains how to get on the list. It replaces the one in `medium/`.
- **One setting, no code:** Settings, General, Features, under Pull requests choose "Collaborators only" (GitHub, February 2026). It's the most closed door. Unticking Pull requests turns them off completely.

It also stops everyone who shows up for the first time, even with the right PR.

## About the Actions and security

The Actions run on `pull_request_target`: they have your repository's permissions, so they never run the PR's code. They only read the title, the description and the author, passed as environment variables. If you change them, don't add a checkout of the PR branch.

That is also why GitHub now blocks `pull_request_target` by default: a workflow that checks out and runs the code of a PR from a fork would run a stranger's code with your repository's permissions. These Actions don't, so allowing the event for them is safe.

## License

MIT, see `LICENSE`.
