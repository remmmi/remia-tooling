#!/usr/bin/env bash
# Hook SessionStart du plugin herdr-sons : install.sh avec le réglage « bibliotheque » du plugin.
exec bash "$(dirname "$0")/plugin-setup.sh" herdr-sons --bibliotheque "${CLAUDE_PLUGIN_OPTION_BIBLIOTHEQUE:-noel}"
