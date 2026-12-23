# /home/ubuntu/backend-app/app.py (web-1)
# 9.8절의 app.py에 9.9절의 Redis Cache 부분을 더한 전체 파일
from flask import Flask, jsonify
import time
app = Flask(__name__)

PRODUCTS = [{"id": 1, "name": "Laptop"}, {"id": 2, "name": "Mouse"}]

def slow_query():
    time.sleep(2)               # slow DB query (2s)
    return PRODUCTS

@app.route('/api/products')
def get_products():
    return jsonify(products=slow_query())

# --- 9.9절에서 추가하는 부분 ---
import redis, json, os
r = redis.Redis(host='10.0.1.21', port=6379,
                password=os.environ['REDIS_PASSWORD'], decode_responses=True)

@app.route('/api/products-cached')
def get_products_cached():
    key = 'products:all'
    cached = r.get(key)
    if cached:                                    # Redis HIT
        return jsonify(cached=True, source='redis', products=json.loads(cached))
    products = slow_query()                       # 2s, Redis MISS
    r.setex(key, 10, json.dumps(products))
    return jsonify(cached=False, source='database', products=products)
# --- 추가 끝 ---

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000)
