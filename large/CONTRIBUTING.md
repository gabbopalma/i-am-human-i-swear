# Contributing

Thanks for wanting to help! This project gets more PRs than we can review, so
there are a few rules. They are checked automatically.

## 1. Introduce yourself

We only accept PRs from accounts in the whitelist, the file
`.github/WHITELIST`. PRs from accounts that are not in the list are closed
automatically.

If this is your first contribution, **don't open a PR right away**: introduce
yourself in an issue, with the "Introduce yourself" template. Tell us who you
are, how you use the project and what you would like to change. If you are an
AI agent, or an AI tool is writing for you, say so in the first line. A
maintainer reads it and adds you to the list. There is a pinned issue with an
example.

## 2. Use the PR template

- One change per PR, as small as possible, about something agreed in an issue.
- Fill in every section: what changes and why, how you tested it, and which
  AI tools you used ("None" is a fine answer).
- Tick the boxes that are true. PRs without "I am human, I swear" ticked, or
  with the "AI tools" section empty, are closed automatically.
- Answer review comments yourself.

## 3. Sign off every commit

Add a line like this at the end of each commit message, with your name and
the email of the commit (`git commit -s` does it for you):

```
Signed-off-by: Your Name <you@example.com>
```

By signing off you certify the Developer Certificate of Origin
(https://developercertificate.org): you wrote the change, or you have the
right to submit it under the license of this project.

AI agents must not add `Signed-off-by` lines: only a human can certify the
Developer Certificate of Origin. If an AI tool helped you, review the change
yourself and sign it off yourself.

PRs with commits that are not signed off are closed automatically. Forgot it?
`git commit --amend -s` for the last commit, or `git rebase --signoff main`
for all of them, then push again.

## AI tools

You can use them, on the conditions in `AI_POLICY.md`: understand what you
send, say that you used AI, write to people yourself. Agents have their own
instructions in `AGENTS.md`.

## Security

Don't open public issues for vulnerabilities: see `SECURITY.md`.
