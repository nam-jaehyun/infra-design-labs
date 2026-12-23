# /home/ubuntu/backend-app/app.py (web-1, web-2): Cache-Aside로 users를 조회한다
from flask import Flask, jsonify
import json, os
import pymysql, redis

app = Flask(__name__)

r = redis.Redis(host=os.environ['REDIS_HOST'], port=6379,
                password=os.environ['REDIS_PASSWORD'], decode_responses=True)
CACHE_TTL = int(os.environ.get('CACHE_TTL', '60'))

def query_users():
    conn = pymysql.connect(host=os.environ['DB_HOST'], user=os.environ['DB_USER'],
                           password=os.environ['DB_PASSWORD'],
                           database=os.environ['DB_NAME'],
                           cursorclass=pymysql.cursors.DictCursor)
    try:
        with conn.cursor() as cur:
            cur.execute('SELECT SLEEP(2)')        # slow DB query (2s)
            cur.execute('SELECT id, name FROM users ORDER BY id')
            return cur.fetchall()
    finally:
        conn.close()

@app.route('/api/users-cached')
def get_users_cached():
    key = 'users:all'
    cached = r.get(key)
    if cached:                                    # Redis HIT
        return jsonify(cached=True, source='redis', users=json.loads(cached))
    users = query_users()                         # 2s, Redis MISS
    r.setex(key, CACHE_TTL, json.dumps(users))
    return jsonify(cached=False, source='database', users=users)

if __name__ == '__main__':
    app.run(host='127.0.0.1', port=5000)
