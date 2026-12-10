#!/usr/bin/env python3
# encoding: utf-8
# CRAZY By @Crazy_vpn
import argparse
import socket, threading, select
MSG = 'WebSocket'
COR = '<font color="null">'
FTAG = '</font>'
PASS = ''
LISTENING_ADDR = '0.0.0.0'
LISTENING_PORT = 80
BUFLEN = 8196 * 8
TIMEOUT = 60
DEFAULT_HOST = "127.0.0.1:22"
RESPONSE = 'HTTP/1.1 101 '+str(COR)+str(MSG)+str(FTAG)+' \r\n\r\n'

class Server(threading.Thread):
    def __init__(self, host, port):
        threading.Thread.__init__(self)
        self.running = False
        self.host = host
        self.port = port
        self.threads = []
        self.threadsLock = threading.Lock()
        self.logLock = threading.Lock()

    def run(self):
        self.soc = socket.socket(socket.AF_INET)
        self.soc.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        self.soc.settimeout(2)
        self.soc.bind((self.host, self.port))
        self.soc.listen()
        self.running = True

        try:
            while self.running:
                try:
                    c, addr = self.soc.accept()
                    c.setblocking(1)
                except socket.timeout:
                    continue

                conn = ConnectionHandler(c, self, addr)
                self.addConn(conn)
                conn.start()
        finally:
            self.running = False
            self.soc.close()

    def printLog(self, log):
        self.logLock.acquire()
        print(log)
        self.logLock.release()

    def addConn(self, conn):
        try:
            self.threadsLock.acquire()
            self.threads.append(conn)
        finally:
            self.threadsLock.release()

    def removeConn(self, conn):
        try:
            self.threadsLock.acquire()
            self.threads.remove(conn)
        finally:
            self.threadsLock.release()

    def close(self):
        try:
            self.running = False
            self.threadsLock.acquire()

            threads = list(self.threads)
            for c in threads:
                c.close()
        finally:
            self.threadsLock.release()


class ConnectionHandler(threading.Thread):
    def __init__(self, socClient, server, addr):
        threading.Thread.__init__(self)
        self.clientClosed = False
        self.targetClosed = True
        self.client = socClient
        self.client_buffer = ''
        self.server = server
        self.log = 'Connection: ' + str(addr)

    def close(self):
        try:
            if not self.clientClosed:
                self.client.shutdown(socket.SHUT_RDWR)
                self.client.close()
        except:
            pass
        finally:
            self.clientClosed = True

        try:
            if not self.targetClosed:
                self.target.shutdown(socket.SHUT_RDWR)
                self.target.close()
        except:
            pass
        finally:
            self.targetClosed = True

    def run(self):
        try:
            self.client.settimeout(10)
            self.client_buffer = self.client.recv(BUFLEN).decode('iso-8859-1')

            hostPort = self.findHeader(self.client_buffer, 'X-Real-Host')

            if hostPort == '':
                hostPort = DEFAULT_HOST

            split = self.findHeader(self.client_buffer, 'X-Split')

            if split != '':
                self.client.recv(BUFLEN)

            host, _, _ = hostPort.partition(':')
            if PASS and self.findHeader(self.client_buffer, 'X-Pass') != PASS:
                self.client.sendall(b'HTTP/1.1 400 WrongPass!\r\n\r\n')
            elif host in {'0.0.0.0', '127.0.0.1', 'localhost'}:
                self.method_CONNECT(hostPort)
            else:
                self.client.sendall(b'HTTP/1.1 403 Forbidden!\r\n\r\n')
        except (OSError, ValueError):
            pass
        finally:
            self.close()
            self.server.removeConn(self)

    def findHeader(self, head, header):
        aux = head.find(header + ': ')

        if aux == -1:
            return ''

        aux = head.find(':', aux)
        head = head[aux+2:]
        aux = head.find('\r\n')

        if aux == -1:
            return ''

        return head[:aux];

    def connect_target(self, host):
        name, separator, port_text = host.partition(':')
        port = int(port_text) if separator else 80
        if name in {'0.0.0.0', 'localhost'}:
            name = '127.0.0.1'
        self.target = socket.create_connection((name, port), timeout=10)
        self.targetClosed = False
        self.target.settimeout(10)

    def method_CONNECT(self, path):
        self.log += ' - CONNECT ' + path

        self.connect_target(path)
        self.client.sendall(RESPONSE.encode('utf-8'))
        self.client_buffer = ''

        self.server.printLog(self.log)
        self.doCONNECT()

    def doCONNECT(self):
        sockets = [self.client, self.target]
        while True:
            ready, _, failed = select.select(sockets, [], sockets, TIMEOUT * 3)
            if failed or not ready:
                return
            for source in ready:
                data = source.recv(BUFLEN)
                if not data:
                    return
                destination = self.target if source is self.client else self.client
                destination.sendall(data)


def parse_args():
    global LISTENING_ADDR, LISTENING_PORT, DEFAULT_HOST, RESPONSE
    parser = argparse.ArgumentParser(description='Proxy WebSocket para SSH')
    parser.add_argument('legacy_port', type=int, nargs='?')
    parser.add_argument('-p', '--port', type=int)
    parser.add_argument('-b', '--bind', default=LISTENING_ADDR)
    parser.add_argument('--target-port', type=int, default=22)
    parser.add_argument('--banner')
    args = parser.parse_args()
    LISTENING_ADDR = args.bind
    LISTENING_PORT = args.port or args.legacy_port or LISTENING_PORT
    DEFAULT_HOST = '127.0.0.1:{}'.format(args.target_port)
    if args.banner is not None:
        banner = args.banner.replace('\r', '').replace('\n', '')
        RESPONSE = 'HTTP/1.1 101 {} \r\n\r\n'.format(banner)


def main(host=LISTENING_ADDR, port=LISTENING_PORT):

    print("\033[0;34m━"*8,"\033[1;32m PROXY WEBSOCKET","\033[0;34m━"*8,"\n")
    print("\033[1;33mIP:\033[1;32m " + LISTENING_ADDR)
    print("\033[1;33mPORTA:\033[1;32m " + str(LISTENING_PORT) + "\n")
    print("\033[0;34m━"*10,"\033[1;32m CRAZY","\033[0;34m━\033[1;37m"*11,"\n")


    server = Server(LISTENING_ADDR, LISTENING_PORT)

    try:
        server.run()
    except KeyboardInterrupt:
        print('Parando...')
    finally:
        server.close()


if __name__ == '__main__':
    parse_args()
    main()
