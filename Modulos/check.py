from datetime import datetime

from flask import Flask, jsonify, request
import re
import subprocess
import sys
import typing as t

app = Flask(__name__)
app.config["DATE_FORMAT"] = None


def run_command(username: str, action: int) -> t.Optional[str]:
    if not isinstance(username, str) or not re.fullmatch(r'[a-zA-Z0-9_][a-zA-Z0-9_.-]{0,63}[$]?', username):
        return "Not exist" if action == 1 else None
    result = subprocess.run(
        ['/bin/check', username, str(action)],
        stdout=subprocess.PIPE, universal_newlines=True, timeout=5, check=True,
    )
    lines = result.stdout.splitlines()
    return lines[0].strip() if lines else None


def user_usuario(username: str) -> t.Optional[str]:
    return run_command(username, 1)


def user_conectados(username: str) -> t.Optional[str]:
    return run_command(username, 2)


def user_limite(username: str) -> t.Optional[str]:
    return run_command(username, 3)


def user_data(username: str) -> t.Optional[str]:
    value = run_command(username, 4)
    date_format = app.config["DATE_FORMAT"]
    if not value or not date_format:
        return value
    try:
        return datetime.strptime(value, "%d/%m/%Y").strftime(date_format)
    except ValueError:
        return value


def user_dias_restantes(username: str) -> t.Optional[str]:
    return run_command(username, 5)


def format_date_for_anymod(date_string):
    date = datetime.strptime(date_string, "%d/%m/%Y")
    formatted_date = date.strftime("%Y-%m-%d-")
    return formatted_date


@app.route('/checkUser', methods=['POST', 'GET'])
def c4g():
    if request.method == 'POST':
        try:
            req_data = request.get_json()
            username = user_usuario(req_data.get("user"))

            if username in (None, "Not exist"):
                user_info = {
                    "username": username,
                    "count_connection": None,
                    "expiration_date": None,
                    "expiration_days": None,
                    "limiter_user": None
                }
            else:
                user_info = {
                    "username": username,
                    "count_connection": user_conectados(username),
                    "expiration_date": user_data(username),
                    "expiration_days": user_dias_restantes(username),
                    "limiter_user": user_limite(username)
                }
            return user_info

        except Exception as e:
            return jsonify({'error': str(e)})
    else:
        try:
            return 'Por favor, use o metodo de requisição correto ! \n\n Checkuser CONECTA4G'
        except Exception as e:
            return jsonify({'error': str(e)})


@app.route('/gl/check/<username>', methods=['POST', 'GET'])
def gl(username):
    if request.method == 'GET':
        try:
            username = user_usuario(username)
            if username in (None, "Not exist"):
                user_info = {
                    "username": username,
                    "count_connection": None,
                    "expiration_date": None,
                    "expiration_days": None,
                    "limit_connection": None
                }
            else:
                user_info = {
                    "username": username,
                    "count_connection": user_conectados(username),
                    "expiration_date": user_data(username),
                    "expiration_days": user_dias_restantes(username),
                    "limit_connection": user_limite(username)
                }
            return user_info

        except Exception as e:
            return jsonify({'error': str(e)})
    else:
        try:
            return 'Por favor, use o método de requisição correto! \n\n Checkuser GL'
        except Exception as e:
            return jsonify({'error': str(e)})


@app.route('/anymod', methods=['POST', 'GET'])
def anymod():
    if request.method == 'POST':
        try:
            data = request.form
            username = data.get('username')
            deviceid = data.get('deviceid')
            user = user_usuario(username)
            if user in (None, "Not exist"):
                return jsonify({
                    "USER_ID": username,
                    "DEVICE": deviceid,
                    "is_active": "false",
                    "Status": "naoencontrado",
                    "uuid": "null"
                })
            else:
                online = int(user_conectados(user))
                limite = int(user_limite(user))
                device = "false" if online > limite else deviceid
                is_active = "false" if online > limite else "true"
                expiry_date = run_command(user, 4)
                days = user_dias_restantes(user)
                return jsonify({
                    "USER_ID": username,
                    "DEVICE": device,
                    "is_active": is_active,
                    "expiration_date": format_date_for_anymod(expiry_date) if expiry_date != "Nunca" else "Nunca",
                    "expiry": f"{days} dias." if days != "Nunca" else "Nunca",
                    "uuid": "null"
                })
        except Exception as e:
            return jsonify({'error': str(e)})
    else:
        try:
            return 'Por favor, use o método de requisição correto! \n\n Checkuser ANY VPN MOD'
        except Exception as e:
            return jsonify({'error': str(e)})


if __name__ == '__main__':
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 9999
    if len(sys.argv) > 2:
        app.config["DATE_FORMAT"] = {"1": "%Y/%m/%d", "2": "%d/%m/%Y"}[sys.argv[2]]
    app.run(host='0.0.0.0', port=port)
