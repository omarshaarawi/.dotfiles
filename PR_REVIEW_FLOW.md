# Reviewing changes with Git and Neovim

In the working tree, press Space d d to open CodeDiff. Use ]f and [f to move
between files and ]c and [c to move between hunks. Press q to return to editing.
Space d h opens the current file's history. For the whole branch, run
`:CodeDiff history origin/main..HEAD` with the appropriate base branch.

Use Space g s for Fugitive status. In a tracked file, Space h p previews the
current hunk and Space h s stages it. Check the result with `git diff --cached`.

## Review a pull request without changing your checkout

From the target repository, substitute the PR number for 123 and choose an
unused directory. This fetches the PR head without switching your current branch.

```sh
git fetch origin pull/123/head
git worktree add --detach ../review-123 FETCH_HEAD
cd ../review-123
nvim
```

Use `:CodeDiff origin/main...` to compare against the merge base, replacing
origin/main with the PR base. Read and submit review comments in T3 or GitHub.

After review, check for changes with `git status --short`. Once the review
worktree is clean, return to your original checkout and run
`git worktree remove ../review-123`.
