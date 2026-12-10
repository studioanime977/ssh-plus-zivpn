#!/bin/bash
# Nombres de binarios según el espacio de usuario del sistema.
sshplus_normalize_arch() {
    case "${1,,}" in
        x86_64|amd64|x64) echo amd64 ;;
        i386|i486|i586|i686|x86|386) echo 386 ;;
        aarch64|arm64) echo arm64 ;;
        armv8l|armv7*|arm7*|armhf) echo armv7 ;;
        armv6*|arm6*) echo armv6 ;;
        armv5*|arm5*|armel) echo armv5 ;;
        ppc64el|ppc64le|powerpc64le) echo ppc64le ;;
        ppc64|powerpc64) echo ppc64 ;;
        loongarch64|loong64) echo loong64 ;;
        mipsel|mipsle) echo mipsle ;;
        mips64el|mips64le) echo mips64le ;;
        riscv64|s390x|mips|mips64) echo "${1,,}" ;;
        *) return 1 ;;
    esac
}

sshplus_arch() {
    local package_arch machine
    package_arch=$(dpkg --print-architecture 2>/dev/null) || package_arch=
    machine=$(uname -m) || return 1
    case "$package_arch" in
        # Raspberry Pi OS también usa armhf en dispositivos ARMv6.
        armhf)
            case "$machine" in
                armv6*|armv5*) sshplus_normalize_arch "$machine" ;;
                *) echo armv7 ;;
            esac ;;
        # Respetar el ABI del paquete incluso con un kernel de otra arquitectura.
        armel) echo armv5 ;;
        '') sshplus_normalize_arch "$machine" || printf '%s\n' "$machine" ;;
        *) sshplus_normalize_arch "$package_arch" || printf '%s\n' "$package_arch" ;;
    esac
}

sshplus_zivpn_asset() {
    case "$1" in
        amd64|arm64) printf 'udp-zivpn-linux-%s\n' "$1" ;;
        armv7) echo udp-zivpn-linux-arm ;;
        *) return 1 ;;
    esac
}
