#!/usr/bin/env bash
# Hook SessionStart du plugin herdr-ouvrir : install.sh, sans réglage.
exec bash "$(dirname "$0")/plugin-setup.sh" herdr-ouvrir
