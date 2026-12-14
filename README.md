<p align="center"><img src="/art/header.png" alt="git-trim header"></p>

---

# git trim
A command to quickly remove merged, pruned, untracked, or stale branches within a Git repository.

## Usage
```sh
git trim
git trim --pruned
git trim -p
# Removes local branches where its remote branch no longer exists

git trim --merged
git trim -m
# Removes local branches already merged into the current branch

git trim --stale
git trim -s
# Removes local branches without commits in the last 3 months

git trim --squashed
git trim -q
# Removes local branches already squash-merged into the current branch

git trim --untracked
git trim -u
# Removes local branches not tracking a remote branch

git trim --reset[=remote]
# Removes all local branches except those existing on remote which defaults to "origin" (requires confirmation)

git trim --all
# Removes all local branches except the current branch (requires confirmation)
```

Of course, you may combine these options where appropriate. For example, `git trim --merged --stale`, would remove both local branches which have been merged with the current branch or are _stale_.

There are three additional options which may also be combined with the options above: `--tracked`, `--remote`, and `--worktrees`.

When the `--tracked` (or `-t`) option is used, the remote tracking branch is also removed. For example, `git trim --merged --tracked` will remove local branches merged into the current branch, and remove the remote branch it's tracking (if any). The `--reset` option never removes remote branches, even with `--tracked`.

When the `--remote` (or `-r`) option is used, `git trim` will remove remote branches instead of local branches. For example, `git trim --stale --remote` will remove remote branches without commits in the last 3 months (stale local branches will not be removed).

Branches checked out in another worktree are skipped by default. When the `--worktrees` (or `-w`) option is used, the worktree is removed along with its branch. For example, `git trim --squashed --worktrees` will remove local branches squash-merged into the current branch, including any checked out in a worktree. A worktree which is locked, contains submodules, or has modified or untracked files is never removed, and its branch is still skipped.

> [!WARNING]
> Removing a worktree deletes its directory, including any _ignored_ files (such as `.env`). Also, a new branch without commits is considered merged, so `git trim --merged --worktrees` will remove a worktree you just created. Use `--dry-run` first to see what would be removed.

Finally, you may also append the `--dry-run` option to any `git-trim` command to simply list the branches which would be deleted instead of actually removing them.

For scripts, add `--porcelain` to get one tab-separated line per branch instead of the human-readable messages. The format is stable and works with or without `--dry-run`:

```
delete<TAB><branch>
delete-remote<TAB><remote><TAB><branch>
delete-worktree<TAB><branch><TAB><worktree path>
skip-worktree<TAB><branch><TAB><worktree path>
```

For `delete-worktree` and `skip-worktree`, the first two tabs separate the record type, branch name, and worktree path. The remaining text is the path and may contain tabs. Worktree paths containing newlines are unsupported.

Nothing is printed when there are no branches to trim. For example, `git trim --squashed --dry-run --porcelain | awk -F'\t' '$1 == "delete" {n++} END {print n+0}'` counts the local branches that would be deleted.

The exit status is nonzero if a deletion fails. With `--porcelain`, it is also nonzero if `--all` or `--reset` is not confirmed, and adding `--dry-run` skips the confirmation.

## Installation

### Basic install
The preferred installation method is to simply save the `git-trim` script somewhere included in your path. For example, copy `git-trim` into an existing included path like `/usr/local/bin`, or add the parent directory to your `PATH` environment.

### Installing via NPM
```sh
npm install --global git-trim
```

### Installing via ZSH

#### [Oh-My-Zsh](http://ohmyz.sh/)

1. Run: `git clone https://github.com/jasonmccreary/git-trim.git $ZSH_CUSTOM/plugins/git-trim`
2. Add `git-trim` to your plugin list: edit `~/.zshrc` and change
   `plugins=(...)` to `plugins=(... git-trim)`

## Updating
Once installed, the easiest way to update is to overwrite your local copy with the latest contents of the `git-trim` script.

### Updating via NPM
```sh
npm update --global git-trim
```

### Updating via ZSH

#### Oh-My-Zsh
```sh
cd $ZSH_CUSTOM/plugins/git-trim
git fetch
git pull
```

## Configuration
By default, `git trim` will never remove the current branch or the default branch of any remote (as set by `git remote set-head <remote> --auto`). However, depending on your branching strategy, you may have additional branches you never want to remove. For example, a `dev` or `staging` branch.

If so, you may set a `gt.exclude` option to your Git configuration, either locally or globally, with a space delimited string of any additional branches you want to exclude from removal.

```sh
git config gt.exclude "dev staging"
# Always exclude the "dev" and "staging" branches from removal
```

You may also use glob patterns (wildcards) to exclude branches matching a pattern.

```sh
git config gt.exclude "dev staging save/*"
# Exclude "dev", "staging", and any branch starting with "save/"
```

If you want `git trim` to be able to remove the default branch, you may set the `gt.protectDefault` option to `false`.

```sh
git config gt.protectDefault false
```

## Reminders after pulling
A `post-merge` hook can tell you when a pull leaves branches ready to trim. It runs `git trim` in dry-run mode, so nothing is removed:

```sh
#!/bin/sh
git trim --squashed --worktrees --dry-run --porcelain | awk -F'\t' '
  $1 == "delete" {n++}
  END {if (n) printf "git-trim: %d %s can be trimmed. Run `git trim --squashed --worktrees --dry-run` to see %s.\n", n, (n == 1 ? "branch" : "branches"), (n == 1 ? "it" : "them")}
' >&2
```

Branches checked out in another worktree are only counted when their worktree can be removed too. Git does not run this hook when `git pull --rebase` has local commits to replay.

To use it in one repository, save it as `.git/hooks/post-merge` and make it executable. With Git 2.54 or later, you can instead save it anywhere and enable it for every repository:

```sh
git config --global hook.git-trim.event post-merge
git config --global hook.git-trim.command ~/path/to/git-trim-reminder
```

## Disclaimer
Some of the options in this command remove branches without warning. Once a branch is removed, it might not be recoverable. You are solely responsible when running this command.

## Credits
There are thousands of commands and aliases for cleaning up branches sprinkled across the internet. I'll specifically link the commands and posts shared in [this Twitter thread](https://twitter.com/gonedark/status/1486721735621677068), [another project](https://github.com/foriequal0/git-trim) for inspiring the name, and [git-open](https://github.com/paulirish/git-open) which I used as a code reference.

And a special thanks to [Caneco](https://twitter.com/caneco) for the logo.

## Contributing
Feel free to open an issue or pull request to help contribute to the project. Currently the only code style requirement is an indentation of two spaces.

## License
Copyright [Jason McCreary](https://github.com/jasonmccreary/). Licensed under [MIT](http://opensource.org/licenses/MIT).
