# /home/ubuntu/backend-app/app.py (web-1)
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

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000)
