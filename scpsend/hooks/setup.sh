#!/usr/bin/env bash
# Hook SessionStart du plugin scpsend : install.sh, sans réglage.
exec bash "$(dirname "$0")/plugin-setup.sh" scpsend
