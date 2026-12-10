#!/bin/bash
set -eu
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
source script/arch.sh

tmp=$(mktemp -d)
trap 'rm -r -- "$tmp"' EXIT
mkdir "$tmp/mock"
cat > "$tmp/mock/dpkg" <<'MOCK'
#!/bin/bash
printf '%s\n' "$TEST_PACKAGE_ARCH"
MOCK
cat > "$tmp/mock/uname" <<'MOCK'
#!/bin/bash
printf '%s\n' "$TEST_UNAME"
MOCK
chmod 0755 "$tmp/mock/dpkg" "$tmp/mock/uname"
export PATH="$tmp/mock:$PATH"

while read -r package machine expected; do
    export TEST_PACKAGE_ARCH="$package" TEST_UNAME="$machine"
    actual=$(bash ssh-plus --architecture)
    [[ "$actual" == "$expected" ]]
    stage="$tmp/$expected"
    bash Install/list --module-dir "$stage"
    cmp Modulos/check-portable "$stage/bin/check"
    cmp Modulos/zipvpn.sh "$stage/bin/zipvpn.sh"
    cmp Modulos/build-badvpn "$stage/bin/build-badvpn"
    if [[ "$expected" == amd64 ]]; then
        cmp Modulos/mtuning "$stage/bin/mtuning"
    else
        cmp Modulos/module-unavailable "$stage/bin/mtuning"
        if file "$stage/bin/"* | grep -F 'ELF'; then
            exit 1
        fi
    fi
    printf '%s → %s OK\n' "$package/$machine" "$actual"
done <<'MATRIX'
amd64 x86_64 amd64
i386 x86_64 386
arm64 aarch64 arm64
armhf aarch64 armv7
armhf armv7l armv7
armhf armv6l armv6
armel armv7l armv5
riscv64 riscv64 riscv64
loong64 loongarch64 loong64
s390x s390x s390x
ppc64el ppc64le ppc64le
ppc64 ppc64 ppc64
mips mips mips
mipsel mips mipsle
mips64 mips64 mips64
mips64el mips64 mips64le
alpha alpha alpha
MATRIX

for target in amd64 arm64; do
    [[ "$(sshplus_zivpn_asset "$target")" == "udp-zivpn-linux-$target" ]]
done
[[ "$(sshplus_zivpn_asset armv7)" == udp-zivpn-linux-arm ]]
! sshplus_zivpn_asset armv6
! sshplus_zivpn_asset riscv64
