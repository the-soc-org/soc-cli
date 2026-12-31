#!/usr/bin/env bash
# Removes the `soc` command added by installer/install.sh.
exec bash "$(dirname -- "${BASH_SOURCE[0]}")/install.sh" --uninstall
