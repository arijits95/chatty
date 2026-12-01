# Branch Protection

`main` is protected by one repository ruleset, **Protect main**, under Settings → Rules → Rulesets. Its bypass list is empty, so the rules apply to everyone, including the repository owner.

This project is maintained by a solo contributor, so the rules stay lightweight: every change reaches `main` through a PR, and CI must be green on a branch that includes the latest `main` before it merges.

## Rules on `main`

| Rule | What it means day to day |
|---|---|
| Require a pull request before merging (0 approvals) | Changes reach `main` only through a PR. No approval is needed, since GitHub doesn't let you approve your own PR. |
| Require status checks to pass: `Build and test`, from GitHub Actions | A PR can merge only after the `iOS CI / Build and test` job passes. A commit pushed straight to `main` hasn't passed it, so direct pushes are rejected too. |
| Require branches to be up to date before merging | If `main` has moved since the branch was last updated, the PR shows "This branch is out-of-date". Click **Update branch**, wait for CI to pass again, then merge. CI then always tests exactly what will land on `main`. |
| Require linear history | `main` has no merge commits. Merge with **Squash and merge** or **Rebase and merge**; **Create a merge commit** is unavailable. |
| Block force pushes | `main`'s history can't be rewritten. To undo a commit on `main`, open a PR with `git revert <sha>`. |
| Restrict deletions | `main` can't be deleted. |

Because nobody can bypass these rules, a broken CI job blocks every merge. If it fails for a reason outside the code, such as a runner or Xcode image problem, fix the workflow in a PR, or temporarily add yourself to the ruleset's bypass list and remove yourself afterwards.

## Not required, on purpose

- **UI tests.** CI skips them until the M4 CI hardening ticket makes them stable.
- **The `Claude PR Review` check.** It is advisory, and it can't run on a PR that changes its own workflow file.
- **Resolving review threads.** Claude's inline findings are suggestions, so an unresolved one doesn't block a merge.

## Merged branches

**Automatically delete head branches** is on (Settings → General), so GitHub deletes a PR's branch when the PR merges. Remove your local copy yourself:

```sh
git switch main && git pull
git branch -D feature/<issue#>-<short-name>
git fetch --prune
```

Use `-D`, not `-d`: after a squash or rebase merge, the branch's original commits aren't on `main`, so Git doesn't recognize the branch as merged.

## Changing the rules

Edit the ruleset under Settings → Rules → Rulesets → **Protect main**, then update this file in the same session so it stays accurate.
