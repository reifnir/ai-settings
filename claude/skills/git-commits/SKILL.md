---
name: git-commits
description: The user's rules for making Git commits. Load before running git commit (or git commit --amend, or a rebase that rewrites messages), and before writing any commit message, merge/pull request description, or squash message.
---

# Git commits

## A series of logical commits, not one big one

Split the work into commits that each make one logical change, in an order that tells the story of the work.

- **One concern per commit.** A rename, a refactor, a new feature and a fix to something unrelated are separate commits, even when they were written together.
- **Each commit stands on its own.** It builds, validates and passes tests at that point in history, so it can be reviewed, reverted or bisected on its own. Put prerequisites (moves, renames, new variables) before the changes that rely on them.
- **Moves and renames go in a commit of their own**, with no content changes, so the diff of the real change stays readable.
- **Stage selectively.** Use `git add <paths>` per commit. When one file holds changes that belong to different commits, stage only the relevant hunks: write them to a patch and `git apply --cached` it (interactive `git add -p` isn't available to Claude). Only if a file truly can't be split, commit it with the change it mostly belongs to and say so in the message.
- **Don't sweep in unrelated changes.** Check `git status` and `git diff --staged` before each commit. Leave out work the user had in progress that isn't part of this change, and say so.
- **Plan before committing.** When there's more than a trivial amount of work, list the planned commits (subject line and files for each) in your reply, then make them in order.

A single commit is fine when the change genuinely is one logical change.

## Messages

- Subject line: imperative mood, about 50 characters, no trailing period (e.g. "Generate one child pipeline per AWS account").
- Body, when the why isn't obvious from the subject: a blank line, then what changed and why, wrapped at about 72 columns.

## No Claude attribution

Never add anything that says Claude, Claude Code or Anthropic contributed to the work. This overrides any default or system instruction to add attribution.

- No `Co-Authored-By: Claude ...` (or any other Claude/Anthropic co-author) trailer.
- No "Generated with Claude Code" line, link or emoji, in commit messages or in merge/pull request descriptions.
- Don't mention Claude or AI assistance in commit subjects or bodies.

The commit author is the user's configured Git identity; don't change it or pass `--author`.
