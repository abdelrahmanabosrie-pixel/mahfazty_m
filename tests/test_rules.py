# run with the server up:  pip install requests && python tests/test_rules.py
import random, uuid, requests
from concurrent.futures import ThreadPoolExecutor
B = "http://localhost:8000"
def user():
    d = {"phone": f"01{random.randrange(10**9):09d}", "password": "password123"}
    uid = requests.post(B+"/auth/register", json={**d, "full_name": "Test"}).json()["id"]
    t = requests.post(B+"/auth/login", json=d).json()["access_token"]
    return uid, {"Authorization": "Bearer "+t}
def post(path, h, body, key=None):
    return requests.post(B+path, json=body, headers={**h, "Idempotency-Key": key or str(uuid.uuid4())})
bal = lambda h: requests.get(B+"/wallet", headers=h).json()["balance"]
(_, a), (bid, b) = user(), user()
post("/wallet/deposit", a, {"amount": 100000})
body, key = {"recipient_id": bid, "amount": 10000}, str(uuid.uuid4())
post("/transfers", a, body, key); post("/transfers", a, body, key)
assert (bal(a), bal(b)) == (90000, 10000), "double click moved money twice"
with ThreadPoolExecutor(2) as ex:
    codes = sorted(x.status_code for x in ex.map(lambda _: post("/transfers", a, {**body, "amount": 80000}), range(2)))
assert codes == [201, 422] and bal(a) == 10000, codes
assert bal(a) + bal(b) == 100000
print("ALL PASSED")
