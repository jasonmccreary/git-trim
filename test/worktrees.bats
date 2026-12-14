#!/usr/bin/env bats

load test_helper

assert_worktree() {
  [ -d "$TEST_ROOT/worktree-$1" ] || {
    echo "expected worktree to exist: $1"
    return 1
  }
}

refute_worktree() {
  if [ -e "$TEST_ROOT/worktree-$1" ] || git worktree list --porcelain | grep -q "^worktree .*/worktree-$1$"; then
    echo "expected worktree to be removed: $1"
    return 1
  fi
}

# Modes
@test "--merged --worktrees removes the worktree and its branch" {
  merged_branch done
  checkout_in_worktree done

  run -0 git trim --merged --worktrees

  assert_output_contains "Removed worktree at $TEST_ROOT/worktree-done."
  assert_output_contains "Deleted branch done"
  refute_worktree done
  refute_branch done
}

@test "--squashed --worktrees removes the worktree and its branch" {
  squashed_branch squashed
  checkout_in_worktree squashed

  run -0 git trim --squashed --worktrees

  refute_worktree squashed
  refute_branch squashed
}

@test "--stale --worktrees removes the worktree and its branch" {
  stale_branch old
  checkout_in_worktree old

  run -0 git trim --stale --worktrees

  refute_worktree old
  refute_branch old
}

@test "--untracked --worktrees removes the worktree and its branch" {
  local_branch wip
  checkout_in_worktree wip

  run -0 git trim --untracked --worktrees

  refute_worktree wip
  refute_branch wip
}

@test "--all --worktrees removes the worktree and its branch" {
  local_branch wip
  checkout_in_worktree wip

  run -0 answer y --all --worktrees

  refute_worktree wip
  refute_branch wip
}

@test "--reset --worktrees removes the worktree and its branch" {
  local_branch wip
  checkout_in_worktree wip

  run -0 answer y --reset --worktrees

  refute_worktree wip
  refute_branch wip
}

@test "-w alone still defaults to pruned" {
  gone_branch gone
  local_branch live
  checkout_in_worktree gone
  checkout_in_worktree live

  run -0 git trim -w

  refute_worktree gone
  refute_branch gone
  assert_worktree live
  assert_branch live
}

@test "--worktrees does not affect --remote" {
  merged_branch done
  push_branch done
  checkout_in_worktree done

  run -0 git trim --merged --remote --worktrees

  refute_remote_branch done
  assert_worktree done
  assert_branch done
}

@test "--worktrees --tracked also removes the remote branch" {
  merged_branch done
  push_branch done
  checkout_in_worktree done

  run -0 git trim --merged --tracked --worktrees

  refute_worktree done
  refute_branch done
  refute_remote_branch done
}

# Kept worktrees
@test "--worktrees keeps a worktree with modified files" {
  merged_branch done
  push_branch done
  checkout_in_worktree done
  echo change >> "$TEST_ROOT/worktree-done/file-done"

  run -0 git trim --merged --tracked --worktrees

  assert_output "Skipping branch done (worktree at $TEST_ROOT/worktree-done has modified or untracked files)."
  assert_worktree done
  assert_branch done
  assert_remote_branch done
}

@test "--worktrees keeps untracked files hidden by configuration" {
  merged_branch done
  checkout_in_worktree done
  git config status.showUntrackedFiles no
  touch "$TEST_ROOT/worktree-done/new"

  run -0 git trim --merged --worktrees

  assert_output_contains "has modified or untracked files"
  [ -e "$TEST_ROOT/worktree-done/new" ]
  assert_branch done
}

@test "--worktrees keeps a locked worktree" {
  merged_branch done
  checkout_in_worktree done
  git worktree lock --reason "in use" "$TEST_ROOT/worktree-done"

  run -0 git trim --merged --worktrees

  assert_output "Skipping branch done (worktree at $TEST_ROOT/worktree-done is locked)."
  assert_worktree done
  assert_branch done
}

@test "--worktrees keeps a worktree containing submodules" {
  git switch -q -c done
  git update-index --add --cacheinfo "160000,$(git rev-parse HEAD),sub"
  git commit -q -m "Add submodule"
  git switch -q main
  git merge -q --no-ff --no-edit done
  checkout_in_worktree done

  run -0 git trim --merged --worktrees

  assert_output_contains "contains submodules"
  assert_worktree done
  assert_branch done
}

@test "--worktrees keeps the main worktree" {
  merged_branch done
  git switch -q done
  git worktree add -q -b other "$TEST_ROOT/worktree-other" main
  cd "$TEST_ROOT/worktree-other"

  run -0 git trim --merged --worktrees

  assert_output "Skipping branch done (worktree at $TEST_ROOT/repo is the main worktree)."
  [ -d "$TEST_ROOT/repo/.git" ]
  assert_branch done
}

@test "--worktrees keeps the worktree of an excluded branch" {
  merged_branch dev
  checkout_in_worktree dev
  git config gt.exclude dev

  run -0 git trim --merged --worktrees

  assert_worktree dev
  assert_branch dev
}

@test "other worktrees are still removed alongside a kept worktree" {
  merged_branch done
  merged_branch dirty
  checkout_in_worktree done
  checkout_in_worktree dirty
  touch "$TEST_ROOT/worktree-dirty/new"

  run -0 git trim --merged --worktrees

  refute_worktree done
  refute_branch done
  assert_worktree dirty
  assert_branch dirty
}

@test "--worktrees removes a branch whose worktree directory is missing" {
  merged_branch done
  checkout_in_worktree done
  rm -r "$TEST_ROOT/worktree-done"

  run -0 git trim --merged --worktrees

  refute_worktree done
  refute_branch done
}

@test "a failed worktree removal keeps the branch and exits nonzero" {
  merged_branch done
  push_branch done
  checkout_in_worktree done
  rm "$TEST_ROOT/worktree-done/.git"

  run -1 git trim --merged --tracked --worktrees

  assert_worktree done
  assert_branch done
  assert_remote_branch done
}

# Output
@test "--worktrees --dry-run lists the worktree without removing it" {
  merged_branch done
  checkout_in_worktree done

  run -0 git trim --merged --worktrees --dry-run

  assert_output "Worktree at $TEST_ROOT/worktree-done will be removed.
done will be deleted."
  assert_worktree done
  assert_branch done
}

@test "--worktrees --dry-run lists a kept worktree as skipped" {
  merged_branch done
  checkout_in_worktree done
  touch "$TEST_ROOT/worktree-done/new"

  run -0 git trim --merged --worktrees --dry-run

  assert_output "Skipping branch done (worktree at $TEST_ROOT/worktree-done has modified or untracked files)."
}

@test "--worktrees --porcelain prints a delete-worktree record" {
  local path="$TEST_ROOT/work tree"
  local expected
  merged_branch done
  checkout_in_worktree done "$path"
  expected=$(printf 'delete-worktree\tdone\t%s\ndelete\tdone' "$path")

  run -0 --separate-stderr git trim --merged --worktrees --porcelain --dry-run
  assert_output "$expected"
  [ -d "$path" ]

  run -0 --separate-stderr git trim --merged --worktrees --porcelain
  assert_output "$expected"
  [ -z "$stderr" ]
  [ ! -e "$path" ]
  refute_branch done
}

@test "--worktrees --porcelain prints a skip-worktree record for a kept worktree" {
  merged_branch done
  checkout_in_worktree done
  touch "$TEST_ROOT/worktree-done/new"

  run -0 --separate-stderr git trim --merged --worktrees --porcelain

  assert_output "$(printf 'skip-worktree\tdone\t%s' "$TEST_ROOT/worktree-done")"
  [ -z "$stderr" ]
}
