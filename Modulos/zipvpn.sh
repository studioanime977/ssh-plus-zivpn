#!/bin/bash
# ZiVPN UDP para SSH PLUS. Si existe MOVIVIP, usa su gestor de protocolos.
set -u

movivip=/etc/movivip/protocolos/zipvpn.sh
dir=/etc/zivpn
config=$dir/config.json
unit=/etc/systemd/system/zivpn.service
binary=/usr/local/bin/zivpn

if [[ "${1:-}" == --help ]]; then
    printf '%s\n' 'Uso: zipvpn.sh [--status]' 'Sin argumentos abre el administrador de ZiVPN.'
    exit 0
fi
if [[ "${1:-}" == --status ]]; then
    exec systemctl --no-pager status zivpn
fi
if [[ $# -ne 0 ]]; then
    printf 'Opción desconocida: %s\n' "$1" >&2
    exit 2
fi
if [[ "$EUID" -ne 0 ]]; then
    printf '%s\n' 'Ejecuta el administrador de ZiVPN como root.' >&2
    exit 1
fi
if [[ -f "$movivip" ]]; then
    exec bash "$movivip"
fi

managed() {
    [[ -f "$config" ]] && grep -qxF '# SSH PLUS ZiVPN' "$unit"
}

install_zivpn() (
    local arch asset port password stage attempt arch_script
    if managed; then
        systemctl daemon-reload && systemctl enable --now zivpn
        return
    fi
    if [[ -e "$dir" || -e "$unit" || -e "$binary" ]] ||
        [[ $(systemctl show -p LoadState --value zivpn) != not-found ]]; then
        printf '%s\n' 'Ya existe una instalación de ZiVPN. Adminístrala con su instalador original.' >&2
        return 1
    fi
    arch_script=$(dirname -- "${BASH_SOURCE[0]}")/../script/arch.sh
    [[ -f "$arch_script" ]] || arch_script=/etc/SSHPlus/arch.sh
    source "$arch_script" || return 1
    arch=$(sshplus_arch) || return 1
    asset=$(sshplus_zivpn_asset "$arch") || {
        printf 'ZiVPN 1.4.9 no publica servidor para %s. Plataformas disponibles: amd64, arm64 y ARMv7.\n' "$arch" >&2
        return 1
    }
    read -r -p 'Puerto UDP [5667]: ' port || return
    port=${port:-5667}
    if [[ ! "$port" =~ ^[1-9][0-9]{0,4}$ ]] || (( port > 65535 )); then
        printf '%s\n' 'Puerto inválido.' >&2
        return 1
    fi
    apt-get install -y ca-certificates curl jq openssl iproute2 || return
    if [[ -n $(ss -H -lun "sport = :$port") ]]; then
        printf 'El puerto UDP %s está ocupado.\n' "$port" >&2
        return 1
    fi

    umask 077
    stage=$(mktemp -d) || return
    trap 'rm -rf -- "$stage"' EXIT
    curl -fL --retry 3 --connect-timeout 15 \
        "https://github.com/zahidbd2/udp-zivpn/releases/download/udp-zivpn_1.4.9/$asset" \
        -o "$stage/zivpn" || return
    password=$(openssl rand -hex 12) || return
    printf '%s\n' "$password" > "$stage/password.txt" || return
    openssl req -x509 -newkey rsa:3072 -nodes -days 365 -subj /CN=zivpn \
        -keyout "$stage/zivpn.key" -out "$stage/zivpn.crt" || return
    jq -n --arg port "$port" --rawfile password "$stage/password.txt" \
        '{listen:(":"+$port),cert:"/etc/zivpn/zivpn.crt",key:"/etc/zivpn/zivpn.key",
          obfs:"zivpn",max_conn:0,auth:{mode:"passwords",config:[($password|sub("\n$";""))]}}' \
        > "$stage/config.json" || return
    cat > "$stage/zivpn.service" <<'UNIT'
# SSH PLUS ZiVPN
[Unit]
Description=ZiVPN UDP
Wants=network-online.target
After=network-online.target

[Service]
WorkingDirectory=/etc/zivpn
ExecStart=/usr/local/bin/zivpn server -c /etc/zivpn/config.json
Restart=on-failure
RestartSec=2
CapabilityBoundingSet=CAP_NET_ADMIN CAP_NET_BIND_SERVICE CAP_NET_RAW

[Install]
WantedBy=multi-user.target
UNIT

    install -d -m 0700 "$dir" &&
        install -m 0600 "$stage/config.json" "$stage/zivpn.key" "$dir/" &&
        install -m 0644 "$stage/zivpn.crt" "$dir/" &&
        install -m 0755 "$stage/zivpn" "$binary" &&
        install -m 0644 "$stage/zivpn.service" "$unit" &&
        systemctl daemon-reload &&
        systemctl enable --now zivpn || return
    if command -v ufw >/dev/null && LC_ALL=C ufw status | grep -q '^Status: active'; then
        ufw allow "$port/udp" || return
    fi
    for ((attempt=0; attempt<10; attempt++)); do
        if systemctl is-active --quiet zivpn && ss -H -lunp "sport = :$port" | grep -q '"zivpn"'; then
            printf '\nZiVPN escucha en UDP %s. Usa la opción 4 para ver la contraseña.\n' "$port"
            return
        fi
        sleep 1
    done
    journalctl -u zivpn --no-pager -n 15
    return 1
)

change_password() (
    local action="$1" password temp previous
    read -r -s -p 'Contraseña ZiVPN: ' password || return
    printf '\n'
    [[ -n "$password" ]] || return 1
    umask 077
    temp=$(mktemp -d "$dir/.change.XXXXXX") || return
    trap 'rm -rf -- "$temp"' EXIT
    previous=$temp/previous.json
    cp -- "$config" "$previous" || return
    printf '%s' "$password" > "$temp/password" || return
    jq --rawfile pass "$temp/password" --arg action "$action" '
        if $action == "add" then
            if (.auth.config | index($pass)) == null then .auth.config += [$pass] else . end
        else
            .auth.config |= map(select(. != $pass))
            | if (.auth.config | length) > 0 then . else error("Conserva al menos una contraseña") end
        end
    ' "$previous" > "$temp/config.json" || return
    cmp -s "$temp/config.json" "$config" && return 0
    mv -- "$temp/config.json" "$config" || return
    if ! systemctl restart zivpn; then
        mv -- "$previous" "$config"
        systemctl restart zivpn
        return 1
    fi
    printf '%s\n' 'Contraseñas actualizadas.'
)

while true; do
    printf '\nZiVPN UDP\n1) Instalar o activar\n2) Estado del servicio\n3) Reiniciar\n4) Listar contraseñas\n5) Agregar contraseña\n6) Quitar contraseña\n7) Ver registros\n0) Volver\n'
    read -r -p 'Opción: ' option || exit 0
    case "$option" in
        0) exit 0 ;;
        2) systemctl --no-pager status zivpn ;;
        7) journalctl -u zivpn --no-pager -n 30 ;;
        1|3|4|5|6)
            (
                flock -x 9 || exit 1
                if [[ "$option" == 1 ]]; then
                    install_zivpn
                    exit $?
                fi
                if ! managed; then
                    printf '%s\n' 'Instala ZiVPN desde esta opción para administrarlo en SSH PLUS.' >&2
                    exit 1
                fi
                case "$option" in
                    3) systemctl restart zivpn ;;
                    4) jq -r '.auth.config[]' "$config" ;;
                    5) change_password add ;;
                    6) change_password remove ;;
                esac
            ) 9>/run/lock/sshplus-zivpn.lock || printf '%s\n' 'No se pudo completar la operación.' >&2
            ;;
        *) printf '%s\n' 'Opción inválida.' ;;
    esac
done
