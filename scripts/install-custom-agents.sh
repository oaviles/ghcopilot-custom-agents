#!/usr/bin/env bash
# Copyright (c) Microsoft Corporation.
# SPDX-License-Identifier: MIT
#
# install-custom-agents.sh
# Install custom agent definitions from a Git repository into this workspace.

set -euo pipefail

## Required Environment Variables:
# CUSTOM_AGENTS_URL - HTTPS Git repository containing .github/agents/*.agent.md

usage() {
  cat <<'EOF'
Usage: CUSTOM_AGENTS_URL=<https-repository-url> \
  ./scripts/install-custom-agents.sh [--force]

Install all .agent.md files under the source repository's .github/agents/
folder into this workspace's ignored .github/agents/ folder.

Options:
  --force  Replace conflicting local agent files
  --help   Show this help message
EOF
}

err() {
  printf 'ERROR: %s\n' "$1" >&2
  exit 1
}

cleanup() {
  if [[ -n "${WORK_DIR:-}" && -d "${WORK_DIR}" ]]; then
    rm -rf -- "${WORK_DIR}"
  fi
}

main() {
  local force=false
  local workspace_root source_agents destination_agents
  local source_file relative_path destination_file
  local conflict_found=false installed_count=0 skipped_count=0
  local -a agent_files=()

  while (($# > 0)); do
    case "$1" in
      --force)
        force=true
        shift
        ;;
      --help|-h)
        usage
        return 0
        ;;
      *)
        err "Unknown option: $1"
        ;;
    esac
  done

  if [[ -z "${CUSTOM_AGENTS_URL:-}" ]]; then
    err "Set CUSTOM_AGENTS_URL to an HTTPS Git repository URL."
  fi

  if [[ ! "${CUSTOM_AGENTS_URL}" == https://* ]]; then
    err "CUSTOM_AGENTS_URL must use HTTPS."
  fi

  if [[ "${CUSTOM_AGENTS_URL}" =~ ^https://[^/@]+@ ]]; then
    err "Do not put credentials in the URL; configure Git credential storage."
  fi

  if ! command -v git >/dev/null 2>&1; then
    err "Git is required but was not found."
  fi

  workspace_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  WORK_DIR="$(mktemp -d)"
  trap cleanup EXIT

  if ! git clone --quiet --depth 1 -- "${CUSTOM_AGENTS_URL}" \
    "${WORK_DIR}/repository"; then
    err "Could not clone the custom agents repository."
  fi

  source_agents="${WORK_DIR}/repository/.github/agents"
  destination_agents="${workspace_root}/.github/agents"

  if [[ ! -d "${source_agents}" ]]; then
    err "The source repository does not contain .github/agents/."
  fi

  mapfile -d '' -t agent_files < <(
    find "${source_agents}" -type f -name '*.agent.md' -print0
  )

  if ((${#agent_files[@]} == 0)); then
    err "No .agent.md files were found in the source repository."
  fi

  for source_file in "${agent_files[@]}"; do
    relative_path="${source_file#"${source_agents}"/}"
    destination_file="${destination_agents}/${relative_path}"

    if [[ -e "${destination_file}" ]]; then
      if [[ ! -f "${destination_file}" ]]; then
        err "Destination exists and is not a regular file: ${relative_path}"
      fi

      if cmp -s -- "${source_file}" "${destination_file}"; then
        continue
      fi

      if [[ "${force}" != true ]]; then
        printf 'ERROR: Local agent conflicts with source: %s\n' \
          "${relative_path}" >&2
        conflict_found=true
      fi
    fi
  done

  if [[ "${conflict_found}" == true ]]; then
    err "Resolve conflicts or rerun with --force to replace them."
  fi

  for source_file in "${agent_files[@]}"; do
    relative_path="${source_file#"${source_agents}"/}"
    destination_file="${destination_agents}/${relative_path}"

    if [[ -f "${destination_file}" ]] && \
      cmp -s -- "${source_file}" "${destination_file}"; then
      skipped_count=$((skipped_count + 1))
      continue
    fi

    mkdir -p "$(dirname "${destination_file}")"
    install -m 0644 -- "${source_file}" "${destination_file}"
    installed_count=$((installed_count + 1))
  done

  printf 'Installed %d agent file(s); skipped %d unchanged file(s).\n' \
    "${installed_count}" "${skipped_count}"
  printf 'Local agents are in %s\n' "${destination_agents}"
}

WORK_DIR=""
main "$@"