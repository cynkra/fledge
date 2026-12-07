# check_clean() works with allowed files

    Code
      check_clean(allowed = "NEWS.md")
    Condition
      Error in `check_clean()`:
      x Found untracked/unstaged/staged file in the git index: 'blop.R'.
      i Please commit or discard it and try again.

---

    Code
      check_clean(allowed = "NEWS.md")
    Condition
      Error in `check_clean()`:
      x Found untracked/unstaged/staged files in the git index: 'blop.R' and 'onemore.R'.
      i Please commit or discard them and try again.

---

    Code
      check_clean(allowed = c("blop.R", "NEWS.md"))
    Condition
      Error in `check_clean()`:
      x Found untracked/unstaged/staged file in the git index: 'onemore.R'.
      i Please commit or discard it and try again.

# check_clean() works with forbidden files

    Code
      check_clean(forbidden = c("blop.R", "DESCRIPTION"))
    Condition
      Error in `check_clean()`:
      x Unindexed change(s) in `blop.R`.
      i Commit the change(s) before running any fledge function again.

---

    Code
      check_clean(forbidden = c("blop.R", "onemore.R"))
    Condition
      Error in `check_clean()`:
      x Unindexed change(s) in `blop.R`, `onemore.R`.
      i Commit the change(s) before running any fledge function again.

