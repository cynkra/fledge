# bump_version() works -- dev

    Code
      bump_version()
    Message
      > Digesting messages from 3 commits.
      v Found 1 NEWS-worthy entry.
      
      -- Updating NEWS --
      
      > Adding new entries to 'NEWS.md'.
      
      -- Updating Version --
      
      v Package version bumped to 0.0.0.9001.
      > Added header to 'NEWS.md'.
      > Committing changes.
      
      -- Tagging Version --
      
      > Creating tag v0.0.0.9001 with tag message derived from 'NEWS.md'.
      ! Run `fledge::finalize_version(push = TRUE)`.

---

    Code
      bump_version(no_change_behavior = "fail")
    Message
      > Digesting messages from 1 commits.
    Condition
      Error in `bump_version_impl()`:
      x No change since last version.
      i Use `no_change_behavior = "bump"` to force a version bump, or `no_change_behavior = "noop"` to do nothing.

---

    Code
      bump_version(no_change_behavior = "noop")
    Message
      > Digesting messages from 1 commits.
      i No change since last version.

---

    Code
      bump_version(no_change_behavior = "bump")
    Message
      > Digesting messages from 1 commits.
      i Same as previous version.
      
      -- Updating NEWS --
      
      > Adding new entries to 'NEWS.md'.
      
      -- Updating Version --
      
      v Package version bumped to 0.0.0.9002.
      > Added header to 'NEWS.md'.
      > Committing changes.
      
      -- Tagging Version --
      
      > Creating tag v0.0.0.9002 with tag message derived from 'NEWS.md'.
      ! Run `fledge::finalize_version(push = TRUE)`.

# bump_version() works -- dev squash

    Code
      bump_version(check_default_branch = FALSE)
    Message
      > Digesting messages from 3 commits.
      v Found 1 NEWS-worthy entry.
      
      -- Updating NEWS --
      
      > Adding new entries to 'NEWS.md'.
      
      -- Updating Version --
      
      v Package version bumped to 0.0.0.9001.
      > Added header to 'NEWS.md'.
      > Committing changes.
      
      -- Tagging Version --
      
      > Creating tag v0.0.0.9001 with tag message derived from 'NEWS.md'.
      ! Run `fledge::finalize_version()`.

---

    Code
      bump_version(no_change_behavior = "fail")
    Message
      > Digesting messages from 2 commits.
    Condition
      Error in `bump_version_impl()`:
      x No change since last version.
      i Use `no_change_behavior = "bump"` to force a version bump, or `no_change_behavior = "noop"` to do nothing.

---

    Code
      bump_version(no_change_behavior = "noop")
    Message
      > Digesting messages from 2 commits.
      i No change since last version.

---

    Code
      bump_version(no_change_behavior = "bump")
    Message
      > Digesting messages from 2 commits.
      i Internal changes only.
      
      -- Updating NEWS --
      
      > Adding new entries to 'NEWS.md'.
      
      -- Updating Version --
      
      v Package version bumped to 0.0.0.9002.
      > Added header to 'NEWS.md'.
      > Committing changes.
      
      -- Tagging Version --
      
      > Creating tag v0.0.0.9002 with tag message derived from 'NEWS.md'.
      ! Run `fledge::finalize_version(push = TRUE)`.

# bump_version() works -- not dev

    Code
      bump_version(which = "major")
    Message
      > Digesting messages from 3 commits.
      v Found 1 NEWS-worthy entry.
      
      -- Updating NEWS --
      
      > Adding new entries to 'NEWS.md'.
      
      -- Updating Version --
      
      v Package version bumped to 1.0.0.
      > Added header to 'NEWS.md'.
      > Committing changes.
      
      -- Preparing package for CRAN release --
      
      * Convert the change log in 'NEWS.md' to release notes.

# bump_version() works -- pre-minor

    Code
      bump_version(which = "pre-minor")
    Message
      > Digesting messages from 1 commits.
      v Found 1 NEWS-worthy entry.
      
      -- Updating NEWS --
      
      > Adding new entries to 'NEWS.md'.
      
      -- Updating Version --
      
      v Package version bumped to 0.0.99.9900.
      > Added header to 'NEWS.md'.
      > Committing changes.
      
      -- Tagging Version --
      
      > Creating tag v0.0.99.9900 with tag message derived from 'NEWS.md'.
      ! Run `fledge::finalize_version(push = TRUE)`.

# bump_version() works -- pre-major

    Code
      bump_version(which = "pre-major")
    Message
      > Digesting messages from 1 commits.
      v Found 1 NEWS-worthy entry.
      
      -- Updating NEWS --
      
      > Adding new entries to 'NEWS.md'.
      
      -- Updating Version --
      
      v Package version bumped to 0.99.99.9900.
      > Added header to 'NEWS.md'.
      > Committing changes.
      
      -- Tagging Version --
      
      > Creating tag v0.99.99.9900 with tag message derived from 'NEWS.md'.
      ! Run `fledge::finalize_version(push = TRUE)`.

# bump_version() errors informatively for forbidden notifications

    Code
      bump_version()
    Condition
      Error in `check_clean()`:
      x Unindexed change(s) in `DESCRIPTION`.
      i Commit the change(s) before running any fledge function again.

# bump_version() errors informatively for wrong branch

    Code
      bump_version()
    Condition
      Error in `check_main_branch()`:
      x Must be on the main branch ("main") for running `bump_version()`.
      i Currently on branch "bla".
      i Consider running `bump_version(check_default_branch = FALSE)`.

# bump_version() errors well for wrong arguments

    Code
      bump_version(no_change_behavior = "blabla")
    Condition
      Error in `bump_version()`:
      ! `no_change_behavior` must be one of "bump", "noop", or "fail", not "blabla".

---

    Code
      bump_version(which = "blabla")
    Condition
      Error in `bump_version()`:
      ! `which` must be one of "dev", "pre-patch", "patch", "pre-minor", "minor", "pre-major", or "major", not "blabla".

# bump_version() does nothing if no preamble and not interactive

    Code
      bump_version()
    Message
      i Can't act non-interactively on a 'NEWS.md' with no fledge-like preamble (HTML comment).

# get_main_branch() fails if neither remote nor configuration give a branch

    Code
      get_main_branch(repo)
    Condition
      Error in `get_main_branch()`:
      x Can't determine the main branch.
      i No remote named "origin" exists, and init.defaultBranch is not set in the local or global Git configuration.
      i Set it with `git config init.defaultBranch <branch>`.

---

    Code
      get_main_branch(repo)
    Condition
      Error in `get_main_branch()`:
      x Can't determine the main branch.
      i The remote "origin" does not report a default branch, and init.defaultBranch is not set in the local or global Git configuration.
      i Set it with `git config init.defaultBranch <branch>`.

