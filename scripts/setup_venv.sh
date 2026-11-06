#!/usr/bin/env bash
set -Eeuo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VENV_DIR="${REPO_DIR}/.venv"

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

if ! dpkg -s python3.12-venv >/dev/null 2>&1; then
  echo "python3.12-venv is required. Install it first: sudo apt-get install -y python3.12-venv" >&2
  exit 1
fi

if ! dpkg -s default-libmysqlclient-dev >/dev/null 2>&1; then
  echo "default-libmysqlclient-dev is required. Install it first: sudo apt-get install -y default-libmysqlclient-dev" >&2
  exit 1
fi

if [[ ! -e /usr/lib/aarch64-linux-gnu/libaio.so.1 ]]; then
  echo "libaio.so.1 is required for Oracle Instant Client on Ubuntu 24.04." >&2
  echo "Create a compatibility symlink first: sudo ln -s /usr/lib/aarch64-linux-gnu/libaio.so.1t64 /usr/lib/aarch64-linux-gnu/libaio.so.1" >&2
  exit 1
fi

rm -rf "${VENV_DIR}"
python3 -m venv "${VENV_DIR}"

"${VENV_DIR}/bin/pip" install --upgrade pip wheel
"${VENV_DIR}/bin/pip" install "setuptools<81"
"${VENV_DIR}/bin/pip" install --no-build-isolation -r "${REPO_DIR}/requirements.txt"

echo "venv setup complete: ${VENV_DIR}"
