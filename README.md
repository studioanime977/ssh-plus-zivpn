# SSH PLUS

Copia local de [SSHPLUS de THEFATHER12](https://github.com/thefather12/SSHPLUS), con los proxies migrados a Python 3 y una opción para administrar ZiVPN UDP.

## Instalación de esta versión

Copia toda esta carpeta a un VPS Debian o Ubuntu y ejecuta desde su interior:

```bash
sudo bash ./ssh-plus
```

El instalador usa el `python3` de la distribución y carga los módulos de la copia local. El instalador heredado modifica ajustes de red y SSH. Usa un VPS de prueba para validar tu combinación de distribución y servicios.

## Arquitecturas Linux

El instalador usa los paquetes nativos de Debian/Ubuntu y detecta la arquitectura del espacio de usuario con `dpkg`. Admite el catálogo de nombres de MOVIVIP para x86-64, x86 de 32 bits, ARM, RISC-V, LoongArch, IBM Z, PowerPC y MIPS. La instalación depende de que tu distribución publique sus dependencias para la arquitectura elegida.

```bash
bash ./ssh-plus --architecture
```

- CheckUser usa un comprobador portátil y consulta las cuentas del panel en `/root/usuarios.db`.
- BadVPN compila el gateway UDP con el compilador nativo cuando lo activas desde **Menú BadVPN → BadVPN PRO** y el servidor todavía no tiene un ejecutable compatible.
- Los módulos heredados cuyo único ejecutable incluido es x86-64 muestran un aviso de disponibilidad en las demás arquitecturas. Los complementos externos conservan sus propios requisitos.

## ZiVPN UDP

Abre `menu`, entra a **Protocolos** y elige **16 · ZiVPN UDP**. También puedes ejecutar `sudo zipvpn.sh` directamente o consultar el servicio con `zipvpn.sh --status`.

- En un VPS con MOVIVIP, se abre su gestor original de `protocolos/zipvpn.sh`, que conserva sus funciones, configuración y requisito de licencia.
- En un VPS con SSH PLUS, el gestor local instala [ZiVPN 1.4.9](https://github.com/zahidbd2/udp-zivpn/releases/tag/udp-zivpn_1.4.9), dispone de binarios para amd64, ARM64 y ARMv7, usa el puerto UDP que elijas (5667 por defecto) y permite listar, agregar y quitar contraseñas. También incluye estado, reinicio y registros. La caducidad y las cuotas pertenecen al gestor de MOVIVIP.

## Componentes heredados

`SSHPlus.tar` es el paquete histórico original que acompaña al repositorio. `ssh-plus` instala desde `Modulos/` e `Install/`, donde están los cambios de esta copia. Funciones opcionales como WebSocket MOD (`PPub.py`) y Conecta5G necesitan complementos externos que el repositorio original no incluye.
