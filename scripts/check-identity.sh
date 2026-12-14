#!/bin/sh
# Pre-commit hook: the commit only goes through if both the author and the
# committer emails are in .github/allowed_signers.
#
# Why: a commit can carry a valid signature and still have the wrong
# identity, such as Git's example values (you@example.com). GitHub cannot
# link those commits to any account, and in a public repository they cannot
# be fixed without rewriting history.
#
# Written in sh rather than Node because it runs on the host, where Node may
# not be on the PATH, for example when it was installed with nvm.
set -eu

LIST=.github/allowed_signers

if [ ! -f "$LIST" ]; then
  echo "$LIST is missing: the commit identity cannot be checked." >&2
  exit 1
fi

# git var returns the identity Git will actually use, including the
# GIT_AUTHOR_EMAIL and GIT_COMMITTER_EMAIL environment variables.
email() {
  git var "$1" 2>/dev/null | sed -n 's/.*<\(.*\)>.*/\1/p'
}

AUTHOR=$(email GIT_AUTHOR_IDENT)
COMMITTER=$(email GIT_COMMITTER_IDENT)
ALLOWED=$(grep -v -e '^[[:space:]]*#' -e '^[[:space:]]*$' "$LIST" | cut -d' ' -f1)

check() {
  if printf '%s\n' "$ALLOWED" | grep -qxF -- "$2"; then
    return 0
  fi
  echo "The commit would go out with $1 email \"${2:-not set}\", which is not in $LIST." >&2
  return 1
}

status=0
check author "$AUTHOR" || status=1
check committer "$COMMITTER" || status=1

if [ "$status" -ne 0 ]; then
  echo "Allowed emails:" >&2
  printf '  %s\n' $ALLOWED >&2
  echo "Check git config --global user.email on the host." >&2
fi
exit "$status"
