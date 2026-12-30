#!/usr/bin/env bash

set -euo pipefail

repo_root="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"

user_dir() {
    case "$(uname -s)" in
    Darwin) printf '%s\n' "${HOME}/Library/Application Support/${1}/User" ;;
    Linux) printf '%s\n' "${HOME}/.config/${1}/User" ;;
    *)
        printf 'unsupported OS: %s\n' "$(uname -s)" >&2
        return 1
        ;;
    esac
}

dump_editor() {
    local repo_name="$1" app_dir="$2" cli="$3" src dst
    src="$(user_dir "${app_dir}")"
    dst="${repo_root}/roles/code_editors/files/${repo_name}"

    if [[ ! -d "${src}" ]]; then
        echo "warn: ${repo_name} config not found: ${src}" >&2
        return 0
    fi

    mkdir -p "${dst}"

    for name in settings.json keybindings.json snippets; do
        [[ -e "${src}/${name}" ]] || continue
        rm -rf "${dst:?}/${name}"
        cp -R "${src}/${name}" "${dst}/${name}"
    done

    if command -v "${cli}" >/dev/null 2>&1; then
        "${cli}" --list-extensions >"${dst}/extensions.txt"
    else
        echo "warn: ${cli} CLI not found" >&2
    fi

    echo "${repo_name} -> ${dst}"
}

dump_editor vscode Code code
dump_editor vscodium VSCodium codium
