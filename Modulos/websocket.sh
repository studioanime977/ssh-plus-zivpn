#!/bin/bash

fun_bar () {
          comando[0]="$1"
          comando[1]="$2"
          (
          [[ -e $HOME/fim ]] && rm $HOME/fim
          ${comando[0]} > /dev/null 2>&1
          ${comando[1]} > /dev/null 2>&1
          touch $HOME/fim
          ) > /dev/null 2>&1 &
          tput civis
		  echo -e "\033[1;31m---------------------------------------------------\033[1;37m"
          echo -ne "${col7}    AGUARDE..\033[1;35m["
          while true; do
          for((i=0; i<18; i++)); do
          echo -ne "\033[1;34m#"
          sleep 0.2s
          done
         [[ -e $HOME/fim ]] && rm $HOME/fim && break
         echo -e "${col5}"
         sleep 1s
         tput cuu1
         tput dl1
         echo -ne "\033[1;37m    AGUARDE..\033[1;35m["
         done
         echo -e "\033[1;35m]\033[1;37m -\033[1;32m INSTALADO !\033[1;37m"
         tput cnorm
		 echo -e "\033[1;31m---------------------------------------------------\033[1;37m"
        }
        

clear&&clear
echo -e "\033[1;31m———————————————————————————————————————————————————\033[1;37m"
echo -e "\033[1;32m             MODDERAJUDA WEBSOCKET SSH "
echo -e "\033[1;31m———————————————————————————————————————————————————\033[1;37m"
echo -e "\033[1;37m      WEBSOCKET SSH USARA A PORTA 80 e 443"
echo
echo -e "\033[1;37m                 INSTALANDO SSL... "
inst_ssl () {

apt-get install stunnel4 -y
echo -e "client = no\n[SSL]\ncert = /etc/stunnel/stunnel.pem\naccept = 443 \nconnect = 127.0.0.1:80" > /etc/stunnel/stunnel.conf
openssl genrsa -out stunnel.key 2048 > /dev/null 2>&1
(echo "" ; echo "" ; echo "" ; echo "" ; echo "" ; echo "" ; echo "@cloudflare" )|openssl req -new -key stunnel.key -x509 -days 1000 -out stunnel.crt 
cat stunnel.crt stunnel.key > stunnel.pem 
mv stunnel.pem /etc/stunnel/
sed -i 's/ENABLED=0/ENABLED=1/g' /etc/default/stunnel4
service stunnel4 restart 
rm -rf /etc/ger-frm/stunnel.crt 
rm -rf /etc/ger-frm/stunnel.key
rm -rf /root/stunnel.crt
rm -rf /root/stunnel.key

}
inst_ssl || exit 1
read -p "  STATUS DE CONEXÃO :" msgbanner
[[ "$msgbanner" = "" ]]&& msgbanner="SSL + Pay"
echo 
echo -e "\033[1;37m                 CONFIGURANDO PYTHON.. "
apt-get install -y python3 screen || exit 1
port=$(netstat -nplt 2>/dev/null | awk '$7 ~ /\/sshd$/ {n=split($4, addr, ":"); print addr[n]; exit}')
port=${port:-22}
screen -S pythonwe -X quit >/dev/null 2>&1 || true
screen -dmS pythonwe python3 /etc/SSHPlus/wsproxy.py -p 80 --target-port "$port" --banner "$msgbanner" || exit 1
printf '%s\n' 'WebSocket iniciado en el puerto 80.'
