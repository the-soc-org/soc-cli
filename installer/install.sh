#!/usr/bin/env bash
# SoC CLI installer for Linux (and macOS).
#   bash installer/install.sh              - make the `soc` command available
#   bash installer/install.sh --uninstall  - remove it again
# It adds this repository folder to PATH in your shell startup files
# (~/.bashrc, ~/.zshrc), inside a marked block that uninstall removes.
set -euo pipefail

ACTION="install"
[[ "${1:-}" == "--uninstall" || "${1:-}" == "uninstall" ]] && ACTION="uninstall"

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
BEGIN_MARK="# >>> soc-cli >>>"
END_MARK="# <<< soc-cli <<<"

# On Windows (Git Bash, MSYS, Cygwin) PATH lives in the registry: use the PowerShell installer.
case "$(uname -s)" in
  MINGW* | MSYS* | CYGWIN*)
    ps1="$(cygpath -w "${REPO_DIR}/installer/windows.ps1")"
    exec powershell.exe -NoProfile -ExecutionPolicy Bypass -File "${ps1}" "${ACTION}"
    ;;
esac

echo "SoC CLI - ${ACTION}"
echo "Folder: ${REPO_DIR}"
echo

# Shell startup files to update: the ones that exist, or one for the current shell.
rc_files=()
for rc in "${HOME}/.bashrc" "${HOME}/.zshrc"; do
  [[ -f "${rc}" ]] && rc_files+=("${rc}")
done
if [[ "$(uname -s)" == "Darwin" && -f "${HOME}/.bash_profile" ]]; then
  rc_files+=("${HOME}/.bash_profile")
fi
if [[ ${#rc_files[@]} -eq 0 ]]; then
  case "${SHELL:-}" in
    */zsh) rc_files=("${HOME}/.zshrc") ;;
    *) rc_files=("${HOME}/.bashrc") ;;
  esac
fi

# Remove an earlier soc-cli block (also one pointing at an old folder location).
remove_block() {
  local rc="$1" tmp
  [[ -f "${rc}" ]] || return 1
  grep -qF "${BEGIN_MARK}" "${rc}" || return 1
  tmp="$(mktemp)"
  awk -v b="${BEGIN_MARK}" -v e="${END_MARK}" '
    $0 == b { skip = 1; next }
    $0 == e { skip = 0; next }
    !skip
  ' "${rc}" >"${tmp}"
  cat "${tmp}" >"${rc}" # keep the original file's permissions and symlinks
  rm -f "${tmp}"
}

if [[ "${ACTION}" == "uninstall" ]]; then
  for rc in "${rc_files[@]}"; do
    if remove_block "${rc}"; then
      echo "[ok] Removed from ${rc}"
    else
      echo "[ok] Nothing to remove in ${rc}"
    fi
  done
  echo
  echo "Done. The soc command is gone in newly opened terminals."
  echo "You can now delete this folder."
  exit 0
fi

if [[ ! -f "${REPO_DIR}/soc" ]]; then
  echo "[error] 'soc' is missing in ${REPO_DIR}." >&2
  echo "Run this installer from inside the downloaded SoC CLI folder." >&2
  exit 1
fi

# A ZIP download can lose the executable bit; restore it.
chmod +x "${REPO_DIR}/soc" "${REPO_DIR}/gh-soc" "${REPO_DIR}"/soc-* "${REPO_DIR}"/installer/*.sh 2>/dev/null || true

for tool in git gh jq; do
  if command -v "${tool}" >/dev/null 2>&1; then
    echo "[ok] ${tool} found"
  else
    echo "[warning] '${tool}' was not found. SoC CLI needs it - see README.md."
  fi
done
echo

quoted_dir="$(printf '%q' "${REPO_DIR}")"
for rc in "${rc_files[@]}"; do
  remove_block "${rc}" || true
  {
    echo "${BEGIN_MARK}"
    echo "case \":\${PATH}:\" in *:${quoted_dir}:*) ;; *) export PATH=${quoted_dir}:\"\${PATH}\" ;; esac"
    echo "${END_MARK}"
  } >>"${rc}"
  echo "[ok] Added to ${rc}"
done

echo
echo "Done. Open a NEW terminal and type:  soc init"
echo "Do not move this folder; if you do, run installer/install.sh again from the new place."
