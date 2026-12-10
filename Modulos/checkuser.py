import re
import subprocess
import sys
import typing as t
from flask import Flask, jsonify, request

a = "{"
b = "}"
LISTENING_PORT = 9999
app = Flask(__name__)
app.config['JSONIFY_PRETTYPRINT_REGULAR'] = True
app.config['JSON_SORT_KEYS'] = False

def run_check(username: str, action: int) -> t.Optional[str]:
    if not isinstance(username, str) or not re.fullmatch(r'[a-zA-Z0-9_][a-zA-Z0-9_.-]{0,63}[$]?', username):
        return "Not exist" if action == 1 else None
    result = subprocess.run(
        ['/bin/userscheck', username, str(action)],
        stdout=subprocess.PIPE, universal_newlines=True, timeout=5, check=True,
    )
    lines = result.stdout.splitlines()
    return lines[0].strip() if lines else None


def get_user(username: str) -> t.Optional[str]:
    return run_check(username, 1)

def cont_online(username: str) -> t.Optional[str]:
    return run_check(username, 2)

def limiter_user(username: str) -> t.Optional[str]:
    return run_check(username, 3)

def check_data(username: str) -> t.Optional[str]:
    return run_check(username, 4)

def check_dias(username: str) -> t.Optional[str]:
    return run_check(username, 5)


@app.route('/checkUser',methods = ['POST', 'GET'])
def check_user():
    if request.method == 'POST':
        try:
            req_data = request.get_json()
            user_get = req_data.get("user")
            username = get_user(user_get)
            if username in (None, "Not exist"):
                user = "Not exist"
                return ("{0}\"username\":\"{1}\",\"count_connection\":\"Null\",\"expiration_date\":\"Null\",\"expiration_days\":\"Null\",\"limiter_user\":\"Null\"{2}" .format(a, user, b))
            else:
                return ("{0}\"username\":\"{1}\",\"count_connection\":\"{2}\",\"expiration_date\":\"{3}\",\"expiration_days\":\"{4}\",\"limiter_user\":\"{5}\"{6}" .format(a, username, cont_online(username), check_data(username), check_dias(username), limiter_user(username), b))
        except Exception as e:
            return jsonify({'error': str(e)})
    else:
        try:
            return 'Cannot GET /checkUser'
        except Exception as e:
            return jsonify({'error': str(e)})


if __name__ == '__main__':
    app.run(
        host='0.0.0.0',
        port=int(sys.argv[1]) if len(sys.argv) > 1 else LISTENING_PORT,
    )
