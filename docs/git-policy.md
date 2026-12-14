# Git policy

> The rules for the mrb-web repository. If an AI agent works in the repository, its instructions point to this document instead of repeating it.
>
> Last aligned: 14 December 2026.

## 1. Purpose

This policy sets common rules for working with Git safely, predictably and in a way that is easy to maintain.

The main goals are:

- Keep `main` stable, with a history that is easy to follow.

- **Preserve the cryptographic signature of every commit that reaches** `main`.

- Route every change through a pull request, even when the same person writes and merges it.

- Set clear rules for branches, commits and merges.

The second goal shapes all the others. `mrb-web` is a public repository and part of the portfolio: the history is on show too. Having every commit signed and verifiable back to the machine that wrote it is part of what the repository demonstrates.

## 2. General workflow

The workflow is:

```text
main
 │
 ├── feat/astro-migration
 ├── feat/tailwind
 ├── chore/devcontainer
 ├── feat/contact-form
 └── docs/git-policy
```

Valid prefixes are `feat/`, `fix/`, `chore/` and `docs/`. There are no others. `feature/` is **not** valid.

Every change is made on its own branch and then merged through a pull request.

Usual flow:

```text
main
  ↓
create branch
  ↓
develop in atomic commits
  ↓
push
  ↓
Pull request
  ↓
Diff review + CI
  ↓
Merge commit
  ↓
main
```

Nobody works directly on `main`.

## 3. One branch, one concern

Each branch solves one thing and is merged as soon as possible. Long branches that mix several concerns end up as pull requests nobody can review and commits that are hard to revert.

If a task grows, it is split:

```text
feat/contact-form
    │
    ├── feat/contact-form-ui
    └── feat/contact-form-endpoint
```

Each part gets its own branch and its own pull request.

If another person or an AI agent ever starts working in the repository, each branch has a single owner and is not shared. The rules in sections 8 and 9 (no rebase and no force push) still apply without exception.

## 4. Protecting `main`

`main` is protected by a GitHub **ruleset**.

Active rules:

- No direct pushes to `main`.

- All changes arrive through a pull request.

- The pull request must pass the CI checks.

- No force pushes to `main`.

- `main` cannot be deleted.

- The only allowed merge method is **merge commit**.

The ruleset does **not** require approvals. GitHub does not let you approve your own pull request, so with a single person in the repository that rule would block every merge. The review is a full read of the diff in the pull request before merging.

> Nobody should be able to overwrite `main` by accident.

### Where the configuration lives

In two places, and it is worth knowing because they easily contradict each other:

- `Settings` → `General` → **Pull Requests** sets which methods the repository allows in general.

- `Settings` → `Rules` → **Rulesets** sets which ones the `main` branch allows.

**The ruleset wins.** If the general setting allows a method and the ruleset does not, the merge is blocked and the button's drop-down shows up empty, with no explanation. When you change one, change the other.

## 5. Pull requests

Every change is merged through a pull request.

A pull request must:

- Have a clear description.

- Explain what problem it solves.

- Include whatever is needed to test the change.

- Document the known limitations it leaves open.

- Pass the automated checks.

- Be reviewed in the Files changed tab before merging, line by line, as if someone else had written it.

### Commits are atomic from the start

Because the branch's commits are kept in `main` (see section 6), there is no later phase in which to clean them up. The quality of the history is decided at commit time.

One commit, one concern. This is **not** acceptable:

```text
Add contact page
Fix styles
Fix build
More changes
Fix typo
```

This is:

```text
feat: add the contact page with a static form
fix: fix the contrast of the send button
```

A commit that touches the scaffolding, the styles and a legacy file at once cannot be partially reverted or tracked down with `git bisect`.

### If a branch has already piled up messy commits

It is not rewritten. The way out is to create a new branch from `main` and rebuild the work in atomic commits, with `git cherry-pick` or by redoing the changes. New commits are created instead of altering existing ones, which is different from rewriting a published branch.

## 6. Merge strategy: merge commit

The strategy for merging pull requests into `main` is:

**Merge commit.**

The branch's commits are kept intact and a merge commit joins them to `main`.

```text
A---B---C---------M
     \           /
      D---E---F--
```

### Why

**It preserves signatures.** This is the main reason. Commits are signed over SSH with an ED25519 key. A merge commit keeps those commits in the history of `main`, with their signatures intact and verifiable back to the machine that wrote them. Any strategy that replaces the commits with new ones breaks that chain.

Other advantages:

- It keeps every commit and its real authorship.

- It shows explicitly when a branch was merged.

- It never requires rewriting history.

### Drawbacks

- `main` gets one merge commit per pull request.

- If branches arrive with messy commits, the history gets messy.

The second drawback is the only one that matters, and **it is solved by the atomic commits rule in section 5**. The two rules are not independent: atomic commits are what make merge commits workable without filling `main` with noise.

### The message body is mandatory

A merge commit has no diff of its own. Without a body, all that remains in `main` is "Merge pull request #N", which says nothing about what came in or why. The body of the merge message summarises the change as a whole.

## 7. Why not squash merge?

Another option would be to squash each pull request into a single commit:

```text
feat/contact-form

A -- B -- C -- D
```

After the pull request:

```text
main

A -- B -- C -- CONTACT
```

### Advantages

- A very clean history on `main`.

- One commit represents a complete feature.

- Temporary commits never reach `main`.

### Why it is not our strategy

**It breaks the signature.** The squashed commit is a new commit, created and signed by GitHub, not by whoever wrote the code. The original commits, with their ED25519 signatures, disappear from the history of `main`. In a repository where each commit's signature is part of what it sets out to show, that loss is not worth the gain in readability.

Also:

- The detailed development history is lost.

- To investigate how a feature evolved you have to look at the pull request, which depends on GitHub still existing and being reachable.

This does not mean squash merge is wrong in general. It is a perfectly valid strategy in projects where per-commit signatures are not a requirement.

## 8. Rebase

**Rebase is disabled in this repository and is not used.**

A rebase rewrites commits: `D` and `E` cease to exist and `D'` and `E'` are created with different hashes.

```text
main:     A---B---C
               \
feature:         D---E
```

After a rebase onto `main`:

```text
A---B---C---D'---E'
```

Even if the recreated commits are signed again with the local key, they are no longer the same objects, and the history loses its link to what was reviewed. Add the fact that it forces a rewrite of the published branch (section 9), and it is out of the workflow.

To keep a branch up to date with `main`, see section 10.

## 9. Force push

**There are no force pushes in this repository.** Neither `--force` nor `--force-with-lease`, not on `main` and not on any other branch.

`--force-with-lease` is indeed safer than `--force`, because it checks that the remote branch is still in the expected state before overwriting it. But the rule is not about protection against collisions: it is about not rewriting signed history that has already been published.

Without rebase, the need to force a push never comes up. The two rules hold each other up.

`--no-verify` is not used either, since it skips the pre-commit hooks, `gitleaks` included.

## 10. Updating a working branch

When `main` moves ahead and a branch in progress needs to catch up:

```bash
git fetch origin
git merge origin/main
```

It creates a merge commit on the branch. It is consistent with section 6 and rewrites nothing.

The rebase alternative is ruled out by section 8.

Stopping a careless `git pull` from rebasing on its own has to be configured on each machine. That command lives in the setup guide, `docs/setup-guide.md`, alongside the rest of the configuration that is not versioned.

## 11. Summary

```text
                 ┌──────────────┐
                 │     main     │
                 │  PROTECTED   │
                 └──────┬───────┘
                        │
                  create branch
                        │
               one branch, one concern
                  atomic commits
                        │
                   Pull request
                        │
                Diff review + CI
                        │
                  Merge commit
               (signatures intact)
                        │
                        ▼
                      main
```

### Main rules

1. **No working directly on** `main`.

2. **Valid prefixes:** `feat/`, `fix/`, `chore/`, `docs/`. `feature/` **is not valid.**

3. **A branch solves a single concern.**

4. **Changes reach** `main` **through a pull request, and the diff is reviewed before merging.**

5. `main` **is protected by a ruleset against direct pushes and force pushes.**

6. **The merge strategy is merge commit, to preserve signatures.**

7. **Commits are atomic from the start, because there is no later cleanup.**

8. **The message body is mandatory in merge commits.**

9. **No rebase.**

10. **No force push, not even with** `--force-with-lease`.

11. **Branches are updated from** `main` **with** `git merge`.

12. **Commits are signed. `--no-verify` is not used.**

### If something here falls short

When a case comes up that this document does not settle, it is decided before writing code, recorded here in a `docs/` pull request, and then applied.
