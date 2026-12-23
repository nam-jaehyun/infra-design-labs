# /home/ubuntu/api-server/app.py (web-1)
from flask import Flask, jsonify
from datetime import datetime
app = Flask(__name__)

@app.route('/api/users')
def get_users():
    return jsonify({"service": "user-service", "users": ["kim", "lee"]})

@app.route('/api/time')
def get_time():
    return jsonify({"service": "time-service", "time": str(datetime.now())})

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000)
