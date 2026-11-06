#!/usr/bin/env bash
set -Eeuo pipefail

if [[ $# -lt 2 ]]; then
  echo "usage: $0 <origin> <command> [extra args...]" >&2
  echo "example: $0 daily-vlist update_vlist" >&2
  exit 1
fi

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VENV_PYTHON="${REPO_DIR}/.venv/bin/python"

if [[ ! -x "${VENV_PYTHON}" ]]; then
  echo "venv python not found: ${VENV_PYTHON}" >&2
  echo "run ${REPO_DIR}/scripts/setup_venv.sh first" >&2
  exit 1
fi

choose_oracle_client_dir() {
  local host_arch
  host_arch="$(uname -m)"
  local candidates=()
  if [[ -n "${ORACLE_CLIENT_DIR:-}" ]]; then
    candidates+=("${ORACLE_CLIENT_DIR}")
  fi
  candidates+=("/opt/oracle/instantclient_21_9" "/home/ubuntu/oracle/instantclient_21_9" "/home/ubuntu/oracle/instantclient_23_26")

  local candidate
  local fallback_candidate=""
  for candidate in "${candidates[@]}"; do
    if [[ ! -e "${candidate}/libclntsh.so" ]]; then
      continue
    fi
    if [[ -z "${fallback_candidate}" ]]; then
      fallback_candidate="${candidate}"
    fi

    local file_desc
    file_desc="$(file -Lb "${candidate}/libclntsh.so" 2>/dev/null || true)"
    if [[ "${host_arch}" == "aarch64" && "${file_desc}" == *"ARM aarch64"* ]]; then
      printf '%s\n' "${candidate}"
      return 0
    fi
    if [[ "${host_arch}" == "x86_64" && "${file_desc}" == *"x86-64"* ]]; then
      printf '%s\n' "${candidate}"
      return 0
    fi
  done
  if [[ -n "${fallback_candidate}" ]]; then
    printf '%s\n' "${fallback_candidate}"
    return 0
  fi
  return 1
}

choose_tns_admin() {
  local client_dir="$1"

  if [[ -n "${TNS_ADMIN:-}" && -e "${TNS_ADMIN}/tnsnames.ora" ]]; then
    printf '%s\n' "${TNS_ADMIN}"
    return 0
  fi

  local admin_dir="${client_dir}/network/admin"
  if [[ ! -d "${admin_dir}" ]]; then
    return 1
  fi

  local default_wallet="${admin_dir}/Wallet_DB202202232053"
  if [[ -e "${default_wallet}/tnsnames.ora" ]]; then
    printf '%s\n' "${default_wallet}"
    return 0
  fi

  local wallet_dir
  shopt -s nullglob
  for wallet_dir in "${admin_dir}"/Wallet_*; do
    if [[ -e "${wallet_dir}/tnsnames.ora" ]]; then
      printf '%s\n' "${wallet_dir}"
      shopt -u nullglob
      return 0
    fi
  done
  shopt -u nullglob

  if [[ -e "${admin_dir}/tnsnames.ora" ]]; then
    printf '%s\n' "${admin_dir}"
    return 0
  fi

  return 1
}

if ! ORACLE_CLIENT_DIR="$(choose_oracle_client_dir)"; then
  echo "oracle client not found. set ORACLE_CLIENT_DIR and retry." >&2
  exit 1
fi

if TNS_ADMIN_RESOLVED="$(choose_tns_admin "${ORACLE_CLIENT_DIR}")"; then
  export TNS_ADMIN="${TNS_ADMIN_RESOLVED}"
fi

export ORACLE_CLIENT_DIR
export LD_LIBRARY_PATH="${ORACLE_CLIENT_DIR}:${LD_LIBRARY_PATH:-}"

cd "${REPO_DIR}"
exec "${VENV_PYTHON}" "${REPO_DIR}/control-oracle-vsong.py" "$@"
