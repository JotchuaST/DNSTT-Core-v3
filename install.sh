#!/usr/bin/env bash
set -euo pipefail

SERVICE_NAME="${SERVICE_NAME:-dnstt-server}"
INSTALL_DIR="${INSTALL_DIR:-/etc/slowdns}"
BIN_PATH="${BIN_PATH:-/usr/local/bin/dnstt-server}"
BACKUP_DIR="${BACKUP_DIR:-/root/respaldo-dns}"
UDP_ADDR="${UDP_ADDR:-:53}"
DNS_PORT="${DNS_PORT:-53}"
NS_DOMAIN="${NS_DOMAIN:-}"
TARGET_ADDR="${TARGET_ADDR:-127.0.0.1:22}"
TUNNEL_MODE="${TUNNEL_MODE:-standard}"
KCP_WINDOW="${KCP_WINDOW:-512}"
EXTRA_ARGS="${EXTRA_ARGS:-}"
SRC_BIN="${SRC_BIN:-}"
FORCE_DOWNLOAD="${FORCE_DOWNLOAD:-0}"

BIN_BASE_URL="${BIN_BASE_URL:-https://raw.githubusercontent.com/JotchuaST/DNSTT-Core-v3/main}"
BIN_URL_AMD64="${BIN_URL_AMD64:-${BIN_BASE_URL}/dnstt-server-amd64}"
BIN_URL_ARM64="${BIN_URL_ARM64:-${BIN_BASE_URL}/dnstt-server-arm64}"

SCRIPT_NAME="HexCustom SlowDNS Manager"
SCRIPT_VERSION="3.0.0"
SCRIPT_AUTHOR="Hex Applications - JotchuaDevz"
SCRIPT_REPO="https://github.com/JotchuaST/DNSTT-Core-v3"
SCRIPT_CONTACT="@pitogod"

if [[ -t 1 ]]; then
  C_RESET=$'\033[0m'; C_BOLD=$'\033[1m'; C_DIM=$'\033[2m'
  C_RED=$'\033[38;5;196m'; C_GREEN=$'\033[38;5;46m'
  C_YELLOW=$'\033[38;5;220m'; C_BLUE=$'\033[38;5;39m'
  C_CYAN=$'\033[38;5;51m'; C_MAGENTA=$'\033[38;5;201m'
  C_WHITE=$'\033[38;5;255m'; C_GRAY=$'\033[38;5;245m'
  C_ORANGE=$'\033[38;5;208m'
else
  C_RESET=''; C_BOLD=''; C_DIM=''; C_RED=''; C_GREEN=''; C_YELLOW=''
  C_BLUE=''; C_CYAN=''; C_MAGENTA=''; C_WHITE=''; C_GRAY=''; C_ORANGE=''
fi

if [[ "${EUID}" -ne 0 ]]; then
  echo -e "${C_RED}Error:${C_RESET} ejecuta como root: ${C_WHITE}sudo bash $0${C_RESET}" >&2
  exit 1
fi

ok()    { echo -e "  ${C_GREEN}${C_BOLD}✔${C_RESET} ${C_GREEN}$*${C_RESET}"; }
warn()  { echo -e "  ${C_YELLOW}${C_BOLD}⚠${C_RESET} ${C_YELLOW}$*${C_RESET}"; }
err()   { echo -e "  ${C_RED}${C_BOLD}✘${C_RESET} ${C_RED}$*${C_RESET}"; }
info()  { echo -e "  ${C_CYAN}${C_BOLD}ℹ${C_RESET} ${C_CYAN}$*${C_RESET}"; }
step()  { echo -e "  ${C_MAGENTA}${C_BOLD}▸${C_RESET} ${C_WHITE}$*${C_RESET}"; }

line() {
  local c="${1:-═}" n="${2:-60}"
  printf "%${n}s" "" | tr ' ' "${c}"
}

box_title() {
  local title="$1" width="${2:-60}"
  local len=${#title}
  local total=$(( width - len ))
  local left=$(( total / 2 ))
  local right=$(( total - left ))
  echo -e "${C_CYAN}${C_BOLD}╔$(line ═ ${width})╗${C_RESET}"
  echo -e "${C_CYAN}${C_BOLD}║$(printf '%*s' ${left} '')${C_WHITE}${C_BOLD}${title}${C_CYAN}$(printf '%*s' ${right} '')║${C_RESET}"
  echo -e "${C_CYAN}${C_BOLD}╚$(line ═ ${width})╝${C_RESET}"
}

banner() {
  clear 2>/dev/null || true
  echo ""
  echo -e "${C_CYAN}${C_BOLD}╔════════════════════════════════════════════════════════════╗${C_RESET}"
  echo -e "${C_CYAN}${C_BOLD}║${C_RESET}                                                            ${C_CYAN}${C_BOLD}║${C_RESET}"
  echo -e "${C_CYAN}${C_BOLD}║${C_RESET}    ${C_MAGENTA}${C_BOLD}◈  HexTunnel SlowDNS Manager  ◈${C_RESET}                      ${C_CYAN}${C_BOLD}║${C_RESET}"
  echo -e "${C_CYAN}${C_BOLD}║${C_RESET}        ${C_WHITE}DNSTT Server · v${SCRIPT_VERSION}${C_RESET}                            ${C_CYAN}${C_BOLD}║${C_RESET}"
  echo -e "${C_CYAN}${C_BOLD}║${C_RESET}        ${C_DIM}by ${SCRIPT_AUTHOR}${C_RESET}                              ${C_CYAN}${C_BOLD}║${C_RESET}"
  echo -e "${C_CYAN}${C_BOLD}║${C_RESET}                                                            ${C_CYAN}${C_BOLD}║${C_RESET}"
  echo -e "${C_CYAN}${C_BOLD}╚════════════════════════════════════════════════════════════╝${C_RESET}"
  echo ""
}

show_credits() {
  banner
  cat <<EOF
${C_CYAN}${C_BOLD}╔════════════════════════════════════════════════════════════╗
║                    ${C_MAGENTA}CRÉDITOS Y AUTORÍA${C_CYAN}                         ║
╚════════════════════════════════════════════════════════════╝${C_RESET}

  ${C_BOLD}${C_WHITE}Proyecto:${C_RESET}
  ${C_CYAN}├─${C_RESET} Nombre      : ${C_WHITE}${SCRIPT_NAME}${C_RESET}
  ${C_CYAN}├─${C_RESET} Versión     : ${C_WHITE}v${SCRIPT_VERSION}${C_RESET}
  ${C_CYAN}├─${C_RESET} Autor       : ${C_MAGENTA}${C_BOLD}${SCRIPT_AUTHOR}${C_RESET}
  ${C_CYAN}├─${C_RESET} Repositorio : ${C_BLUE}${SCRIPT_REPO}${C_RESET}
  ${C_CYAN}└─${C_RESET} Contacto    : ${C_BLUE}${SCRIPT_CONTACT}${C_RESET}

  ${C_BOLD}${C_WHITE}Tecnologías:${C_RESET}
  ${C_CYAN}├─${C_RESET} ${C_GREEN}dnstt-server${C_RESET} — Túnel DNS (SlowDNS)
  ${C_CYAN}├─${C_RESET} ${C_GREEN}systemd${C_RESET}      — Gestión del servicio
  ${C_CYAN}├─${C_RESET} ${C_GREEN}iptables${C_RESET}     — CT --notrack UDP
  ${C_CYAN}└─${C_RESET} ${C_GREEN}sysctl${C_RESET}       — Tuning del kernel

  ${C_BOLD}${C_WHITE}Créditos especiales:${C_RESET}
  ${C_CYAN}├─${C_RESET} ${C_WHITE}dnstt${C_RESET} — David Fifield (${C_BLUE}https://www.bamsoftware.com${C_RESET})
  ${C_CYAN}├─${C_RESET} ${C_WHITE}SlowDNS${C_RESET} — Concepto de túnel DNS
  ${C_CYAN}└─${C_RESET} ${C_WHITE}Comunidad${C_RESET} — Mirrors de binarios y feedback

  ${C_BOLD}${C_WHITE}Licencia:${C_RESET} ${C_GREEN}MIT${C_RESET} — Software libre

  ${C_GRAY}════════════════════════════════════════════════════════════${C_RESET}
  ${C_DIM}Hecho con ${C_RED}❤${C_DIM} para la comunidad · ${C_GRAY}${SCRIPT_CONTACT}${C_RESET}
  ${C_GRAY}════════════════════════════════════════════════════════════${C_RESET}

EOF
}

detect_port_users() {
  local port="${1:-$DNS_PORT}" result=""
  if command -v ss >/dev/null 2>&1; then
    result="$(ss -lunp 2>/dev/null | grep -E ":${port}\b" || true)"
  fi
  if [[ -z "${result}" ]] && command -v netstat >/dev/null 2>&1; then
    result="$(netstat -lunp 2>/dev/null | grep -E ":${port}\b" || true)"
  fi
  if [[ -z "${result}" ]] && command -v lsof >/dev/null 2>&1; then
    result="$(lsof -nP -i "UDP:${port}" 2>/dev/null || true)"
  fi
  echo "${result}"
}

check_port_conflict() {
  local port="${1:-$DNS_PORT}"
  local users
  users="$(detect_port_users "${port}")"

  if [[ -z "${users}" ]]; then
    ok "Puerto UDP ${port} disponible"
    return 0
  fi

  if systemctl is-active --quiet "${SERVICE_NAME}" 2>/dev/null; then
    warn "Servicio ${SERVICE_NAME} activo en UDP ${port}. Se detendrá para reinstalar."
    return 0
  fi

  if echo "${users}" | grep -qiE "dnstt-server|slowdns|${SERVICE_NAME}"; then
    warn "Proceso previo dnstt/slowdns usando UDP ${port}. Se limpiará."
    return 0
  fi

  echo ""
  echo -e "${C_RED}${C_BOLD}╔══════════════════════════════════════════════════════════╗${C_RESET}"
  echo -e "${C_RED}${C_BOLD}║   ✘  INSTALACIÓN CANCELADA — CONFLICTO DE PUERTO         ║${C_RESET}"
  echo -e "${C_RED}${C_BOLD}╚══════════════════════════════════════════════════════════╝${C_RESET}"
  echo ""
  err "El puerto UDP ${C_WHITE}${C_BOLD}${port}${C_RESET} está OCUPADO por otro proceso."
  echo ""
  info "Procesos detectados en UDP ${port}:"
  echo "${users}" | sed 's/^/      /'
  echo ""
  info "¿Por qué se cancela? DNSTT necesita el puerto libre para escuchar."
  echo ""
  echo -e "  ${C_GREEN}${C_BOLD}▸ Opción A:${C_RESET} ${C_WHITE}Liberar el puerto${C_RESET}"
  echo -e "      ${C_DIM}sudo fuser -k ${port}/udp${C_RESET}"
  echo -e "      ${C_DIM}sudo systemctl stop <servicio-que-usa-el-puerto>${C_RESET}"
  echo ""
  echo -e "  ${C_GREEN}${C_BOLD}▸ Opción B:${C_RESET} ${C_WHITE}Cambiar el puerto de dnstt${C_RESET}"
  echo -e "      ${C_DIM}DNS_PORT=5353 sudo bash $0${C_RESET}"
  echo -e "      ${C_DIM}# O edita DNS_PORT en el menú interactivo${C_RESET}"
  echo ""
  return 1
}

download_binary() {
  local dest="$1"
  local arch urls=() url

  arch="$(uname -m)"
  case "${arch}" in
    x86_64|amd64) arch="amd64"; urls+=("${BIN_URL_AMD64}") ;;
    aarch64|arm64|armv8*) arch="arm64"; urls+=("${BIN_URL_ARM64}") ;;
    *) err "Arquitectura no soportada: ${arch}"; return 1 ;;
  esac

  case "${arch}" in
    amd64) [[ "${BIN_URL_AMD64}" != "${BIN_BASE_URL}/dnstt-server-amd64" ]] && urls+=("${BIN_BASE_URL}/dnstt-server-amd64") ;;
    arm64) [[ "${BIN_URL_ARM64}" != "${BIN_BASE_URL}/dnstt-server-arm64" ]] && urls+=("${BIN_BASE_URL}/dnstt-server-arm64") ;;
  esac

  for url in "${urls[@]}"; do
    [[ -z "${url}" ]] && continue
    step "Descargando de: ${C_DIM}${url}${C_RESET}"

    if command -v curl >/dev/null 2>&1; then
      if curl -fsSL --connect-timeout 15 --max-time 120 -o "${dest}" "${url}" 2>/dev/null; then
        if [[ -s "${dest}" ]]; then
          chmod +x "${dest}"
          ok "Binario descargado (${arch})"
          return 0
        fi
      fi
    fi
    if command -v wget >/dev/null 2>&1; then
      if wget -q --timeout=15 --tries=1 -O "${dest}" "${url}" 2>/dev/null; then
        if [[ -s "${dest}" ]]; then
          chmod +x "${dest}"
          ok "Binario descargado (${arch})"
          return 0
        fi
      fi
    fi
  done

  rm -f "${dest}" 2>/dev/null || true
  err "No se pudo descargar el binario de ninguna fuente."
  echo ""
  info "Puedes descargarlo manualmente:"
  echo -e "      ${C_WHITE}wget -O /usr/local/bin/dnstt-server <URL-del-binario>${C_RESET}"
  echo -e "      ${C_WHITE}chmod +x /usr/local/bin/dnstt-server${C_RESET}"
  echo ""
  info "O especifica la URL con: ${C_DIM}BIN_BASE_URL=https://tu-fuente.com bash $0${C_RESET}"
  echo ""
  return 1
}

find_default_binary() {
  local arch candidate
  arch="$(uname -m)"
  case "${arch}" in
    x86_64|amd64) arch="amd64" ;;
    aarch64|arm64|armv8*) arch="arm64" ;;
  esac
  for candidate in \
    "./dnstt-server-${arch}" \
    "./bin/dnstt-server-${arch}" \
    "./dnstt-server" \
    "$(dirname "$0")/bin/dnstt-server-${arch}" \
    "$(dirname "$0")/dnstt-server-${arch}" \
    "${BIN_PATH}"; do
    if [[ -f "${candidate}" ]]; then
      echo "${candidate}"
      return 0
    fi
  done
  return 1
}

backup_keys() {
  if [[ -f "${INSTALL_DIR}/server.key" || -f "${INSTALL_DIR}/server.pub" ]]; then
    mkdir -p "${BACKUP_DIR}"
    cp -f "${INSTALL_DIR}/server.key" "${BACKUP_DIR}/" 2>/dev/null || true
    cp -f "${INSTALL_DIR}/server.pub" "${BACKUP_DIR}/" 2>/dev/null || true
    chmod 600 "${BACKUP_DIR}/server.key" 2>/dev/null || true
    ok "Llaves respaldadas en ${BACKUP_DIR}"
  fi
}

apply_notrack() {
  local ipt
  modprobe nf_conntrack 2>/dev/null || true
  for ipt in iptables ip6tables; do
    command -v "${ipt}" >/dev/null 2>&1 || continue
    if ! "${ipt}" -t raw -C PREROUTING -p udp --dport "${DNS_PORT}" -j CT --notrack 2>/dev/null; then
      "${ipt}" -t raw -A PREROUTING -p udp --dport "${DNS_PORT}" -j CT --notrack 2>/dev/null || true
    fi
    if ! "${ipt}" -t raw -C OUTPUT -p udp --sport "${DNS_PORT}" -j CT --notrack 2>/dev/null; then
      "${ipt}" -t raw -A OUTPUT -p udp --sport "${DNS_PORT}" -j CT --notrack 2>/dev/null || true
    fi
  done
}

remove_notrack() {
  local ipt
  for ipt in iptables ip6tables; do
    command -v "${ipt}" >/dev/null 2>&1 || continue
    while "${ipt}" -t raw -D PREROUTING -p udp --dport "${DNS_PORT}" -j CT --notrack 2>/dev/null; do :; done
    while "${ipt}" -t raw -D OUTPUT -p udp --sport "${DNS_PORT}" -j CT --notrack 2>/dev/null; do :; done
  done
}

apply_sysctl() {
  cat >/etc/sysctl.d/99-slowdns-tuning.conf <<EOF
net.core.rmem_max=8388608
net.core.wmem_max=8388608
net.core.rmem_default=2097152
net.core.wmem_default=2097152
EOF
  sysctl --system >/dev/null 2>&1 || true
}

stop_and_uninstall() {
  local purge="${1:-0}"
  step "Buscando servicios y procesos anteriores..."

  backup_keys

  local svc
  for svc in dnstt-server slowdns dnstt "${SERVICE_NAME}"; do
    if systemctl list-unit-files "${svc}.service" >/dev/null 2>&1 || \
       [[ -f "/etc/systemd/system/${svc}.service" || -f "/lib/systemd/system/${svc}.service" ]]; then
      systemctl stop "${svc}" 2>/dev/null || true
      systemctl disable "${svc}" 2>/dev/null || true
      rm -f "/etc/systemd/system/${svc}.service" "/lib/systemd/system/${svc}.service"
      ok "Servicio ${svc} detenido y eliminado."
    fi
  done

  if pgrep -f 'dnstt-server|slowdns' >/dev/null 2>&1; then
    pkill -f 'dnstt-server|slowdns' 2>/dev/null || true
    sleep 1
    ok "Procesos residuales terminados."
  fi

  systemctl daemon-reload 2>/dev/null || true
  systemctl reset-failed 2>/dev/null || true
  remove_notrack
  ok "Reglas CT --notrack limpiadas en UDP ${DNS_PORT}."

  if [[ "${purge}" == "1" ]]; then
    rm -f "${BIN_PATH}" /usr/local/bin/dnstt-server /usr/local/bin/slowdns /usr/bin/dnstt-server /usr/bin/slowdns
    rm -rf /etc/slowdns /opt/slowdns /etc/dnstt
    rm -f /etc/sysctl.d/99-slowdns-tuning.conf
    sysctl --system >/dev/null 2>&1 || true
    ok "Binarios y configuración eliminados (respaldo en ${BACKUP_DIR})."
  fi

  local leftover
  leftover="$(detect_port_users "${DNS_PORT}")"
  if [[ -z "${leftover}" ]]; then
    ok "Validación: puerto UDP ${DNS_PORT} completamente libre."
  else
    warn "Aún hay otro proceso usando UDP ${DNS_PORT}:"
    echo "${leftover}"
  fi
}

install_or_update() {
  local src="${1:-$SRC_BIN}"
  local need_download=0
  local tmp_dl=""

  if ! check_port_conflict "${DNS_PORT}"; then
    return 1
  fi

  if [[ "${FORCE_DOWNLOAD}" == "1" ]]; then
    need_download=1
  elif [[ -n "${src}" ]]; then
    if [[ ! -f "${src}" ]]; then
      err "No existe el binario: ${src}"
      return 1
    fi
  elif [[ ! -x "${BIN_PATH}" ]]; then
    need_download=1
  fi

  if [[ "${need_download}" == "1" ]]; then
    info "Binario no encontrado en el sistema. Descargando..."
    tmp_dl="/tmp/dnstt-server-dl-$$"
    if ! download_binary "${tmp_dl}"; then
      return 1
    fi
    src="${tmp_dl}"
  fi

  stop_and_uninstall 0
  mkdir -p "${INSTALL_DIR}"

  if [[ -n "${src}" ]]; then
    install -m 0755 "${src}" "${BIN_PATH}"
    ok "Binario instalado en ${BIN_PATH}"
  fi
  [[ -n "${tmp_dl}" ]] && rm -f "${tmp_dl}" 2>/dev/null || true

  if [[ ! -f "${INSTALL_DIR}/server.key" || ! -f "${INSTALL_DIR}/server.pub" ]]; then
    if [[ -f "${BACKUP_DIR}/server.key" && -f "${BACKUP_DIR}/server.pub" ]]; then
      cp -f "${BACKUP_DIR}/server.key" "${BACKUP_DIR}/server.pub" "${INSTALL_DIR}/"
      chmod 600 "${INSTALL_DIR}/server.key"
      ok "Llaves restauradas desde ${BACKUP_DIR}"
    else
      info "Generando llaves Noise en ${INSTALL_DIR}..."
      "${BIN_PATH}" -gen-key -privkey-file "${INSTALL_DIR}/server.key" -pubkey-file "${INSTALL_DIR}/server.pub"
      chmod 600 "${INSTALL_DIR}/server.key"
      ok "Llaves nuevas generadas."
    fi
  fi

  apply_notrack
  ok "Reglas CT --notrack aplicadas en UDP ${DNS_PORT}."
  apply_sysctl
  ok "Buffers UDP del kernel configurados (8 MB max)."

  if [[ -z "${NS_DOMAIN}" ]]; then
    warn "NS_DOMAIN está vacío; no se creó el servicio systemd."
    return 1
  fi

  cat >/etc/systemd/system/${SERVICE_NAME}.service <<EOF
[Unit]
Description=HexTunnel SlowDNS (dnstt-server)
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=${BIN_PATH} -udp ${UDP_ADDR} -privkey-file ${INSTALL_DIR}/server.key -ns ${NS_DOMAIN} -target ${TARGET_ADDR} -mode ${TUNNEL_MODE} -kcp-window ${KCP_WINDOW} ${EXTRA_ARGS}
Restart=on-failure
RestartSec=5s
LimitNOFILE=1048576

[Install]
WantedBy=multi-user.target
EOF

  systemctl daemon-reload
  systemctl enable "${SERVICE_NAME}" >/dev/null 2>&1 || true
  systemctl restart "${SERVICE_NAME}"
  sleep 1

  validate_stack
  post_install_summary
  return 0
}

post_install_summary() {
  local pubkey
  pubkey="$(cat "${INSTALL_DIR}/server.pub" 2>/dev/null || echo '(no disponible)')"
  echo ""
  echo -e "${C_GREEN}${C_BOLD}╔══════════════════════════════════════════════════════════╗${C_RESET}"
  echo -e "${C_GREEN}${C_BOLD}║      ✔  INSTALACIÓN COMPLETADA EXITOSAMENTE               ║${C_RESET}"
  echo -e "${C_GREEN}${C_BOLD}╚══════════════════════════════════════════════════════════╝${C_RESET}"
  echo ""
  echo -e "  ${C_BOLD}${C_CYAN}Información importante:${C_RESET}"
  echo -e "  ${C_CYAN}├─${C_RESET} Dominio NS : ${C_WHITE}${NS_DOMAIN}${C_RESET}"
  echo -e "  ${C_CYAN}├─${C_RESET} Puerto UDP : ${C_WHITE}${DNS_PORT}${C_RESET}"
  echo -e "  ${C_CYAN}├─${C_RESET} Target     : ${C_WHITE}${TARGET_ADDR}${C_RESET}"
  echo -e "  ${C_CYAN}├─${C_RESET} Modo       : ${C_WHITE}${TUNNEL_MODE}${C_RESET}"
  echo -e "  ${C_CYAN}├─${C_RESET} KCP Window : ${C_WHITE}${KCP_WINDOW}${C_RESET}"
  echo -e "  ${C_CYAN}└─${C_RESET} PubKey     : ${C_GREEN}${pubkey}${C_RESET}"
  echo ""
  echo -e "  ${C_YELLOW}${C_BOLD}Recuerda configurar los registros DNS:${C_RESET}"
  echo -e "  ${C_YELLOW}  ${NS_DOMAIN} NS ns.tudominio.com${C_RESET}"
  echo -e "  ${C_YELLOW}  A record apuntando a la IP de este servidor${C_RESET}"
  echo ""
}

validate_stack() {
  echo ""
  echo -e "  ${C_BOLD}${C_CYAN}--- Validación del servidor SlowDNS ---${C_RESET}"
  echo ""

  if [[ -x "${BIN_PATH}" ]]; then
    ok "Binario presente: ${BIN_PATH}"
  else
    err "No existe binario ejecutable en ${BIN_PATH}"
  fi

  if systemctl is-active --quiet "${SERVICE_NAME}" 2>/dev/null; then
    ok "Servicio ${SERVICE_NAME}: ACTIVO"
  else
    err "Servicio ${SERVICE_NAME}: INACTIVO"
  fi

  local port_info
  port_info="$(detect_port_users "${DNS_PORT}")"
  if [[ -n "${port_info}" ]]; then
    ok "Escuchando en UDP ${DNS_PORT}:"
    echo "    ${C_DIM}${port_info}${C_RESET}"
  else
    err "Nada escuchando en UDP ${DNS_PORT}"
  fi

  if command -v iptables >/dev/null 2>&1 && \
     iptables -t raw -C PREROUTING -p udp --dport "${DNS_PORT}" -j CT --notrack 2>/dev/null; then
    ok "iptables raw CT --notrack (UDP ${DNS_PORT}): ACTIVO"
  else
    warn "iptables raw CT --notrack (UDP ${DNS_PORT}): NO configurado"
  fi

  local rmem
  rmem="$(sysctl -n net.core.rmem_max 2>/dev/null || echo 0)"
  if [[ "${rmem}" -ge 4194304 ]]; then
    ok "net.core.rmem_max = ${rmem}"
  else
    warn "net.core.rmem_max = ${rmem} (recomendado >= 4194304)"
  fi

  local pid nofile
  pid="$(systemctl show -p MainPID --value "${SERVICE_NAME}" 2>/dev/null || echo 0)"
  if [[ "${pid}" -gt 0 && -r "/proc/${pid}/limits" ]]; then
    nofile="$(grep -i 'Max open files' "/proc/${pid}/limits" | awk '{print $4}')"
    ok "LimitNOFILE activo (PID ${pid}): ${nofile}"
  fi

  if [[ -f "${INSTALL_DIR}/server.pub" ]]; then
    echo ""
    echo -e "  ${C_BOLD}PubKey (${INSTALL_DIR}/server.pub):${C_RESET}"
    echo -e "  ${C_GREEN}$(cat "${INSTALL_DIR}/server.pub")${C_RESET}"
  else
    warn "No se encontró ${INSTALL_DIR}/server.pub"
  fi
  echo ""
}

show_detailed_status() {
  banner
  box_title "ESTADO DETALLADO DEL SISTEMA"

  echo ""
  echo -e "  ${C_BOLD}${C_WHITE}▸ Servicio${C_RESET}"
  if systemctl is-active --quiet "${SERVICE_NAME}" 2>/dev/null; then
    local pid
    pid="$(systemctl show -p MainPID --value "${SERVICE_NAME}" 2>/dev/null || echo 0)"
    echo -e "  ${C_GREEN}  ● ACTIVO${C_RESET}  ${C_DIM}(PID: ${pid})${C_RESET}"
  else
    echo -e "  ${C_RED}  ● INACTIVO${C_RESET}"
  fi

  echo ""
  echo -e "  ${C_BOLD}${C_WHITE}▸ Puerto UDP ${DNS_PORT}${C_RESET}"
  local port_info
  port_info="$(detect_port_users "${DNS_PORT}")"
  if [[ -n "${port_info}" ]]; then
    echo -e "  ${C_GREEN}  ● EN USO${C_RESET}"
    echo "${port_info}" | sed 's/^/      /'
  else
    echo -e "  ${C_GRAY}  ○ LIBRE${C_RESET}"
  fi

  echo ""
  echo -e "  ${C_BOLD}${C_WHITE}▸ Archivos${C_RESET}"
  [[ -x "${BIN_PATH}" ]] && echo -e "  ${C_GREEN}  ✔${C_RESET} ${BIN_PATH}" || echo -e "  ${C_RED}  ✘${C_RESET} ${BIN_PATH}"
  [[ -f "${INSTALL_DIR}/server.key" ]] && echo -e "  ${C_GREEN}  ✔${C_RESET} ${INSTALL_DIR}/server.key" || echo -e "  ${C_RED}  ✘${C_RESET} ${INSTALL_DIR}/server.key"
  [[ -f "${INSTALL_DIR}/server.pub" ]] && echo -e "  ${C_GREEN}  ✔${C_RESET} ${INSTALL_DIR}/server.pub" || echo -e "  ${C_RED}  ✘${C_RESET} ${INSTALL_DIR}/server.pub"
  [[ -f "/etc/systemd/system/${SERVICE_NAME}.service" ]] && echo -e "  ${C_GREEN}  ✔${C_RESET} /etc/systemd/system/${SERVICE_NAME}.service" || echo -e "  ${C_RED}  ✘${C_RESET} systemd unit"

  echo ""
  echo -e "  ${C_BOLD}${C_WHITE}▸ iptables (CT --notrack)${C_RESET}"
  if command -v iptables >/dev/null 2>&1; then
    local rules
    rules="$(iptables -t raw -L PREROUTING -n 2>/dev/null | grep -c "udp dpt:${DNS_PORT}" || echo 0)"
    if [[ "${rules}" -gt 0 ]]; then
      echo -e "  ${C_GREEN}  ● ${rules} regla(s) activa(s)${C_RESET}"
    else
      echo -e "  ${C_YELLOW}  ○ Sin reglas${C_RESET}"
    fi
  else
    echo -e "  ${C_GRAY}  ○ iptables no disponible${C_RESET}"
  fi

  echo ""
  echo -e "  ${C_BOLD}${C_WHITE}▸ sysctl (buffers UDP)${C_RESET}"
  local rmem wmem
  rmem="$(sysctl -n net.core.rmem_max 2>/dev/null || echo 0)"
  wmem="$(sysctl -n net.core.wmem_max 2>/dev/null || echo 0)"
  echo -e "  ${C_CYAN}  ├─${C_RESET} rmem_max = ${C_WHITE}${rmem}${C_RESET}"
  echo -e "  ${C_CYAN}  └─${C_RESET} wmem_max = ${C_WHITE}${wmem}${C_RESET}"

  echo ""
  echo -e "  ${C_BOLD}${C_WHITE}▸ Configuración actual${C_RESET}"
  local ns_detected="${NS_DOMAIN}"
  if [[ -z "${ns_detected}" && -f "/etc/systemd/system/${SERVICE_NAME}.service" ]]; then
    ns_detected="$(grep -oP '(?<=-ns )\S+' "/etc/systemd/system/${SERVICE_NAME}.service" 2>/dev/null | head -1 || true)"
  fi
  echo -e "  ${C_CYAN}  ├─${C_RESET} Dominio NS : ${C_WHITE}${ns_detected:-no configurado}${C_RESET}"
  echo -e "  ${C_CYAN}  ├─${C_RESET} Target     : ${C_WHITE}${TARGET_ADDR}${C_RESET}"
  echo -e "  ${C_CYAN}  ├─${C_RESET} Modo       : ${C_WHITE}${TUNNEL_MODE}${C_RESET}"
  echo -e "  ${C_CYAN}  └─${C_RESET} KCP Window : ${C_WHITE}${KCP_WINDOW}${C_RESET}"

  if [[ -f "${INSTALL_DIR}/server.pub" ]]; then
    echo ""
    echo -e "  ${C_BOLD}${C_WHITE}▸ PubKey${C_RESET}"
    echo -e "  ${C_GREEN}  $(cat "${INSTALL_DIR}/server.pub")${C_RESET}"
  fi
  echo ""
}

show_pubkey_and_config() {
  echo ""
  if [[ -f "${INSTALL_DIR}/server.pub" ]]; then
    echo -e "  ${C_BOLD}Clave pública:${C_RESET}"
    echo -e "  ${C_GREEN}  $(cat "${INSTALL_DIR}/server.pub")${C_RESET}"
  else
    warn "No existe ${INSTALL_DIR}/server.pub"
  fi
  if [[ -f "/etc/systemd/system/${SERVICE_NAME}.service" ]]; then
    echo ""
    echo -e "  ${C_BOLD}Unidad systemd (/etc/systemd/system/${SERVICE_NAME}.service):${C_RESET}"
    sed 's/^/    /' "/etc/systemd/system/${SERVICE_NAME}.service"
  else
    warn "No existe unidad /etc/systemd/system/${SERVICE_NAME}.service"
  fi
  echo ""
}

install_menu_command() {
  local self_path
  self_path="$(readlink -f "${BASH_SOURCE[0]:-$0}" 2>/dev/null)"
  [[ -z "${self_path}" ]] && self_path="$0"

  if [[ ! -f "${self_path}" ]]; then
    err "No se puede determinar la ruta del script."
    return 1
  fi

  if [[ -f /usr/local/bin/slowdns ]] && cmp -s "${self_path}" /usr/local/bin/slowdns 2>/dev/null; then
    ok "El comando 'slowdns' ya está instalado y actualizado."
    return 0
  fi

  install -m 0755 "${self_path}" /usr/local/bin/slowdns
  ok "Comando instalado: ${C_BOLD}slowdns${C_RESET}"
  info "Úsalo así: ${C_WHITE}sudo slowdns${C_RESET}"
  info "Abre el menú principal desde cualquier lugar."
}

auto_install_cmd() {
  if [[ ! -f /usr/local/bin/slowdns ]]; then
    local self_path
    self_path="$(readlink -f "${BASH_SOURCE[0]:-$0}" 2>/dev/null)"
    [[ -z "${self_path}" ]] && self_path="$0"
    [[ -f "${self_path}" ]] && install -m 0755 "${self_path}" /usr/local/bin/slowdns 2>/dev/null || true
  fi
}

interactive_install() {
  banner
  box_title "ASISTENTE DE INSTALACIÓN"

  echo ""
  echo -e "  ${C_YELLOW}${C_BOLD}Este asistente instalará/actualizará DNSTT Server${C_RESET}"
  echo -e "  ${C_DIM}Responde las preguntas o presiona Enter para valores por defecto${C_RESET}"
  echo ""

  echo -e "  ${C_BOLD}${C_MAGENTA}▸ PASO 1/5 — BINARIO${C_RESET}"
  echo -e "  $(line ─ 56)"
  local def_bin input_bin
  def_bin="$(find_default_binary || true)"
  echo -e "  ${C_DIM}Déjalo vacío para descarga automática desde internet${C_RESET}"
  read -r -p "  Ruta del binario local [${def_bin:-auto-descarga}]: " input_bin || true
  input_bin="${input_bin:-$def_bin}"

  if [[ -n "${input_bin}" && ! -f "${input_bin}" ]]; then
    err "El archivo no existe: ${input_bin}"
    return 1
  fi
  [[ -n "${input_bin}" ]] && ok "Binario local: ${input_bin}" || info "Se descargará automáticamente"

  echo ""

  echo -e "  ${C_BOLD}${C_MAGENTA}▸ PASO 2/5 — DOMINIO NS${C_RESET}"
  echo -e "  $(line ─ 56)"
  local input_ns
  while [[ -z "${input_ns:-}" ]]; do
    read -r -p "  Dominio NS (ej. ns1.tudominio.com): " input_ns || true
    [[ -z "${input_ns}" ]] && err "El dominio NS es obligatorio."
  done
  NS_DOMAIN="${input_ns}"
  ok "Dominio NS: ${NS_DOMAIN}"

  echo ""

  echo -e "  ${C_BOLD}${C_MAGENTA}▸ PASO 3/5 — PUERTO UDP${C_RESET}"
  echo -e "  $(line ─ 56)"
  local input_port
  read -r -p "  Puerto UDP [${DNS_PORT}]: " input_port || true
  DNS_PORT="${input_port:-$DNS_PORT}"
  UDP_ADDR=":${DNS_PORT}"
  ok "Puerto: UDP ${DNS_PORT}"

  echo ""

  echo -e "  ${C_BOLD}${C_MAGENTA}▸ PASO 4/5 — MODO Y TARGET${C_RESET}"
  echo -e "  $(line ─ 56)"
  local input_mode input_target
  read -r -p "  Modo (standard/shorttxt/bond) [${TUNNEL_MODE}]: " input_mode || true
  TUNNEL_MODE="${input_mode:-$TUNNEL_MODE}"

  echo -e "  ${C_DIM}Target: TCP destino (ej. 127.0.0.1:22) o 'socks5'${C_RESET}"
  read -r -p "  Target [${TARGET_ADDR}]: " input_target || true
  if [[ "${input_target}" == "socks5" ]]; then
    EXTRA_ARGS="-socks5 ${EXTRA_ARGS}"
  elif [[ -n "${input_target}" ]]; then
    TARGET_ADDR="${input_target}"
  fi

  echo ""

  echo -e "  ${C_BOLD}${C_MAGENTA}▸ PASO 5/5 — FLAGS EXTRA${C_RESET}"
  echo -e "  $(line ─ 56)"
  local input_extra
  read -r -p "  Flags extra (opcional, ej. -calibrate): " input_extra || true
  [[ -n "${input_extra}" ]] && EXTRA_ARGS="${input_extra}"

  echo ""
  echo -e "  ${C_BOLD}${C_GREEN}▸ RESUMEN DE INSTALACIÓN${C_RESET}"
  echo -e "  $(line ─ 56)"
  echo -e "  ${C_CYAN}├─${C_RESET} Binario      : ${C_WHITE}${input_bin:-auto-descarga}${C_RESET}"
  echo -e "  ${C_CYAN}├─${C_RESET} Dominio NS   : ${C_WHITE}${NS_DOMAIN}${C_RESET}"
  echo -e "  ${C_CYAN}├─${C_RESET} Puerto UDP   : ${C_WHITE}${DNS_PORT}${C_RESET}"
  echo -e "  ${C_CYAN}├─${C_RESET} Modo         : ${C_WHITE}${TUNNEL_MODE}${C_RESET}"
  echo -e "  ${C_CYAN}├─${C_RESET} Target       : ${C_WHITE}${TARGET_ADDR}${C_RESET}"
  echo -e "  ${C_CYAN}└─${C_RESET} Flags extra  : ${C_WHITE}${EXTRA_ARGS:-ninguno}${C_RESET}"
  echo ""

  read -r -p "  ¿Continuar con la instalación? [S/n]: " confirm || true
  if [[ "${confirm,,}" == "n" || "${confirm,,}" == "no" ]]; then
    info "Instalación cancelada por el usuario."
    return 0
  fi

  install_or_update "${input_bin}"
}

show_menu_status() {
  local svc_status="${C_RED}${C_BOLD}● DETENIDO${C_RESET}"
  if systemctl is-active --quiet "${SERVICE_NAME}" 2>/dev/null; then
    svc_status="${C_GREEN}${C_BOLD}● ACTIVO${C_RESET}"
  fi

  local ns_detected="${NS_DOMAIN}"
  if [[ -z "${ns_detected}" && -f "/etc/systemd/system/${SERVICE_NAME}.service" ]]; then
    ns_detected="$(grep -oP '(?<=-ns )\S+' "/etc/systemd/system/${SERVICE_NAME}.service" 2>/dev/null | head -1 || true)"
  fi

  echo -e "  ${C_CYAN}${C_BOLD}────────────────────────────────────────────────────────────${C_RESET}"
  echo -e "  ${C_CYAN}${C_BOLD}│${C_RESET} Servicio : ${svc_status}  ${C_CYAN}│${C_RESET}  Puerto UDP: ${C_WHITE}${DNS_PORT}${C_RESET}"
  [[ -n "${ns_detected}" ]] && \
    echo -e "  ${C_CYAN}${C_BOLD}│${C_RESET} Dominio  : ${C_WHITE}${ns_detected}${C_RESET}"
  echo -e "  ${C_CYAN}${C_BOLD}────────────────────────────────────────────────────────────${C_RESET}"
}

interactive_menu() {
  auto_install_cmd

  while true; do
    banner
    show_menu_status
    echo ""
    echo -e "  ${C_BOLD}${C_CYAN}╭─ ACCIONES PRINCIPALES ─────────────────────────────────╮${C_RESET}"
    echo -e "  ${C_BOLD}${C_CYAN}│${C_RESET}                                                        ${C_BOLD}${C_CYAN}│${C_RESET}"
    echo -e "  ${C_BOLD}${C_CYAN}│${C_RESET}  ${C_BOLD}${C_CYAN}[1]${C_RESET}  ${C_WHITE}Instalar / Reinstalar DNSTT Server${C_RESET}                ${C_BOLD}${C_CYAN}│${C_RESET}"
    echo -e "  ${C_BOLD}${C_CYAN}│${C_RESET}  ${C_BOLD}${C_CYAN}[2]${C_RESET}  ${C_WHITE}Estado detallado del sistema${C_RESET}                      ${C_BOLD}${C_CYAN}│${C_RESET}"
    echo -e "  ${C_BOLD}${C_CYAN}│${C_RESET}  ${C_BOLD}${C_CYAN}[3]${C_RESET}  ${C_WHITE}Control del servicio (start/stop/restart)${C_RESET}        ${C_BOLD}${C_CYAN}│${C_RESET}"
    echo -e "  ${C_BOLD}${C_CYAN}│${C_RESET}  ${C_BOLD}${C_CYAN}[4]${C_RESET}  ${C_WHITE}Ver configuración y PubKey${C_RESET}                        ${C_BOLD}${C_CYAN}│${C_RESET}"
    echo -e "  ${C_BOLD}${C_CYAN}│${C_RESET}  ${C_BOLD}${C_CYAN}[5]${C_RESET}  ${C_WHITE}Ver logs en tiempo real (Ctrl+C para volver)${C_RESET}      ${C_BOLD}${C_CYAN}│${C_RESET}"
    echo -e "  ${C_BOLD}${C_CYAN}│${C_RESET}  ${C_BOLD}${C_CYAN}[6]${C_RESET}  ${C_WHITE}Regenerar claves Noise${C_RESET}                            ${C_BOLD}${C_CYAN}│${C_RESET}"
    echo -e "  ${C_BOLD}${C_CYAN}│${C_RESET}                                                        ${C_BOLD}${C_CYAN}│${C_RESET}"
    echo -e "  ${C_BOLD}${C_CYAN}├─ GESTIÓN ──────────────────────────────────────────────┤${C_RESET}"
    echo -e "  ${C_BOLD}${C_CYAN}│${C_RESET}                                                        ${C_BOLD}${C_CYAN}│${C_RESET}"
    echo -e "  ${C_BOLD}${C_CYAN}│${C_RESET}  ${C_BOLD}${C_CYAN}[7]${C_RESET}  ${C_YELLOW}Apagar servicio y limpiar reglas NOTRACK${C_RESET}          ${C_BOLD}${C_CYAN}│${C_RESET}"
    echo -e "  ${C_BOLD}${C_CYAN}│${C_RESET}  ${C_BOLD}${C_CYAN}[8]${C_RESET}  ${C_RED}Desinstalar COMPLETAMENTE (respalda llaves)${C_RESET}       ${C_BOLD}${C_CYAN}│${C_RESET}"
    echo -e "  ${C_BOLD}${C_CYAN}│${C_RESET}  ${C_BOLD}${C_CYAN}[9]${C_RESET}  ${C_WHITE}Instalar comando 'slowdns'${C_RESET}                        ${C_BOLD}${C_CYAN}│${C_RESET}"
    echo -e "  ${C_BOLD}${C_CYAN}│${C_RESET}  ${C_BOLD}${C_CYAN}[10]${C_RESET} ${C_WHITE}Créditos e información del proyecto${C_RESET}              ${C_BOLD}${C_CYAN}│${C_RESET}"
    echo -e "  ${C_BOLD}${C_CYAN}│${C_RESET}                                                        ${C_BOLD}${C_CYAN}│${C_RESET}"
    echo -e "  ${C_BOLD}${C_CYAN}│${C_RESET}  ${C_BOLD}${C_CYAN}[0]${C_RESET}  ${C_WHITE}Salir${C_RESET}                                            ${C_BOLD}${C_CYAN}│${C_RESET}"
    echo -e "  ${C_BOLD}${C_CYAN}╰────────────────────────────────────────────────────────╯${C_RESET}"
    echo ""
    read -r -p "  ${C_MAGENTA}${C_BOLD}▸${C_RESET} ${C_WHITE}Selecciona una opción:${C_RESET} " opt || break
    echo ""

    case "${opt}" in
      1)
        interactive_install || true
        read -r -p "  Presiona Enter para continuar..." _ || break
        ;;
      2)
        show_detailed_status
        read -r -p "  Presiona Enter para continuar..." _ || break
        ;;
      3)
        echo -e "  ${C_BOLD}Control del servicio:${C_RESET}"
        echo -e "  ${C_CYAN}[a]${C_RESET} Iniciar   ${C_CYAN}[b]${C_RESET} Detener   ${C_CYAN}[c]${C_RESET} Reiniciar   ${C_CYAN}[d]${C_RESET} Estado"
        read -r -p "  Acción: " ctl_opt || true
        case "${ctl_opt}" in
          a|A) systemctl start "${SERVICE_NAME}" && ok "Servicio iniciado." || err "Error al iniciar." ;;
          b|B) systemctl stop "${SERVICE_NAME}" && ok "Servicio detenido." || err "Error al detener." ;;
          c|C) systemctl restart "${SERVICE_NAME}" && ok "Servicio reiniciado." || err "Error al reiniciar." ;;
          d|D) systemctl status "${SERVICE_NAME}" --no-pager || true ;;
          *) warn "Opción inválida." ;;
        esac
        validate_stack
        read -r -p "  Presiona Enter para continuar..." _ || break
        ;;
      4)
        show_pubkey_and_config
        read -r -p "  Presiona Enter para continuar..." _ || break
        ;;
      5)
        echo -e "  ${C_YELLOW}Mostrando logs de ${SERVICE_NAME} (Ctrl+C para salir)...${C_RESET}"
        echo ""
        journalctl -u "${SERVICE_NAME}" -n 50 -f || true
        ;;
      6)
        read -r -p "  ¿Regenerar llaves Noise? Se respaldarán las actuales [s/N]: " confirm || true
        if [[ "${confirm,,}" == "s" ]]; then
          backup_keys
          rm -f "${INSTALL_DIR}/server.key" "${INSTALL_DIR}/server.pub"
          if [[ -x "${BIN_PATH}" ]]; then
            "${BIN_PATH}" -gen-key -privkey-file "${INSTALL_DIR}/server.key" -pubkey-file "${INSTALL_DIR}/server.pub"
            chmod 600 "${INSTALL_DIR}/server.key"
            ok "Nuevas llaves generadas."
            systemctl restart "${SERVICE_NAME}" 2>/dev/null || true
          else
            err "Binario no encontrado. Instala primero."
          fi
        else
          info "Cancelado."
        fi
        read -r -p "  Presiona Enter para continuar..." _ || break
        ;;
      7)
        stop_and_uninstall 0
        read -r -p "  Presiona Enter para continuar..." _ || break
        ;;
      8)
        echo -e "  ${C_RED}${C_BOLD}⚠  ADVERTENCIA: Esta acción eliminará todo.${C_RESET}"
        read -r -p "  ¿Seguro? Escribe SI para confirmar: " confirm || true
        if [[ "${confirm}" == "SI" ]]; then
          stop_and_uninstall 1
        else
          info "Cancelado."
        fi
        read -r -p "  Presiona Enter para continuar..." _ || break
        ;;
      9)
        install_menu_command
        read -r -p "  Presiona Enter para continuar..." _ || break
        ;;
      10)
        show_credits
        read -r -p "  Presiona Enter para continuar..." _ || break
        ;;
      0)
        echo -e "  ${C_GREEN}¡Hasta luego!${C_RESET}"
        exit 0
        ;;
      *)
        warn "Opción inválida: '${opt}'"
        sleep 1
        ;;
    esac
  done
}

usage() {
  cat <<EOF

${C_CYAN}${C_BOLD}${SCRIPT_NAME}${C_RESET} — v${SCRIPT_VERSION}
${C_DIM}by ${SCRIPT_AUTHOR}${C_RESET}

${C_BOLD}USO INTERACTIVO (menú):${C_RESET}
  sudo bash $0
  sudo slowdns

${C_BOLD}USO AUTOMÁTICO:${C_RESET}
  ${C_CYAN}# Instalar con binario local${C_RESET}
  NS_DOMAIN=ns1.tudominio.com sudo bash $0 --install-binary ./dnstt-server-amd64

  ${C_CYAN}# Instalar descargando binario automáticamente${C_RESET}
  NS_DOMAIN=ns1.tudominio.com sudo bash $0 --install-download

  ${C_CYAN}# Validar stack${C_RESET}
  sudo bash $0 --validate

  ${C_CYAN}# Desinstalar${C_RESET}
  sudo bash $0 --uninstall
  sudo bash $0 --uninstall --purge

${C_BOLD}OPCIONES:${C_RESET}
  ${C_CYAN}--install-binary <ruta>${C_RESET}   Instala desde binario local
  ${C_CYAN}--install-download${C_RESET}        Fuerza descarga del binario
  ${C_CYAN}--validate${C_RESET}               Valida puerto UDP, servicio, NOTRACK, sysctl
  ${C_CYAN}--uninstall${C_RESET}              Apaga y desinstala servicios previos
  ${C_CYAN}--purge${C_RESET}                  Con --uninstall, elimina /etc/slowdns
  ${C_CYAN}--menu${C_RESET}                   Abre el menú interactivo
  ${C_CYAN}--credits${C_RESET}                Muestra los créditos
  ${C_CYAN}--version${C_RESET}                Muestra la versión
  ${C_CYAN}-h, --help${C_RESET}               Muestra esta ayuda

${C_BOLD}VARIABLES DE ENTORNO:${C_RESET}
  NS_DOMAIN           Dominio NS (obligatorio para instalar)
  DNS_PORT            Puerto UDP (default: 53)
  TARGET_ADDR         Target TCP (default: 127.0.0.1:22)
  TUNNEL_MODE         standard/shorttxt/bond (default: standard)
  KCP_WINDOW          KCP window size (default: 512)
  EXTRA_ARGS          Flags extra (ej. -calibrate -socks5 -mtu 1200)
  BIN_BASE_URL        URL base para descarga de binarios
  BIN_URL_AMD64       URL directa del binario amd64
  BIN_URL_ARM64       URL directa del binario arm64

${C_BOLD}EJEMPLOS:${C_RESET}
  ${C_CYAN}# Puerto alternativo si el 53 está ocupado${C_RESET}
  DNS_PORT=5353 NS_DOMAIN=ns1.tudominio.com sudo bash $0 --install-download

  ${C_CYAN}# Modo SOCKS5 con calibración${C_RESET}
  EXTRA_ARGS="-socks5 -calibrate" NS_DOMAIN=ns1.tudominio.com sudo bash $0 --install-download

  ${C_CYAN}# Usar un mirror personalizado${C_RESET}
  BIN_BASE_URL=https://mi-mirror.com/dnstt NS_DOMAIN=ns1.tudominio.com sudo bash $0 --install-download

EOF
}

ACTION=""
PURGE=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --install-binary)
      SRC_BIN="${2:-}"
      ACTION="install"
      shift 2
      ;;
    --install-download)
      ACTION="install"
      FORCE_DOWNLOAD=1
      shift
      ;;
    --validate)
      ACTION="validate"
      shift
      ;;
    --uninstall)
      ACTION="uninstall"
      shift
      ;;
    --purge)
      PURGE=1
      shift
      ;;
    --menu)
      ACTION="menu"
      shift
      ;;
    --credits)
      show_credits
      exit 0
      ;;
    --version)
      echo "${SCRIPT_NAME} v${SCRIPT_VERSION}"
      echo "Autor: ${SCRIPT_AUTHOR}"
      echo "Repo:  ${SCRIPT_REPO}"
      exit 0
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      err "Opción desconocida: $1"
      usage
      exit 1
      ;;
  esac
done

case "${ACTION}" in
  install)
    install_or_update "${SRC_BIN}"
    ;;
  validate)
    validate_stack
    ;;
  uninstall)
    stop_and_uninstall "${PURGE}"
    ;;
  menu)
    interactive_menu
    ;;
  "")
    if [[ -n "${NS_DOMAIN}" || "${FORCE_DOWNLOAD}" == "1" ]]; then
      install_or_update "${SRC_BIN}"
    else
      interactive_menu
    fi
    ;;
esac
