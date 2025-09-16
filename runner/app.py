import asyncio, os, time, signal, yaml, logging
from aiohttp import ClientSession, ClientTimeout
from prometheus_client import start_http_server, Counter, Gauge, Histogram

logging.basicConfig(level=logging.INFO, format='[%(asctime)s] %(levelname)s: %(message)s')

INTERVAL = int(os.getenv('SCRAPE_INTERVAL', '15'))
TARGETS_FILE = os.getenv('TARGETS_FILE', '/etc/targets/targets.yaml')
PORT = int(os.getenv('PORT', '8000'))

REQ_TOTAL = Counter('synthetic_request_total', 'Requests by status class', ['target','status_class'])
UP = Gauge('synthetic_availability', 'Availability (1 up, 0 down)', ['target'])
LATENCY = Histogram('synthetic_latency_seconds', 'End-to-end HTTP latency', ['target'],
                    buckets=(0.05,0.1,0.2,0.3,0.5,0.75,1,1.5,2,3,5,8,13))

def load_targets():
    with open(TARGETS_FILE, 'r') as f:
        data = yaml.safe_load(f)
    targets = data.get('targets', [])
    return [(t.get('name') or t['url'], t['url']) for t in targets]

async def probe(session: ClientSession, name: str, url: str):
    t0 = time.perf_counter()
    status_class = 'error'
    try:
        async with session.get(url) as resp:
            status = resp.status
            status_class = f"{status // 100}xx"
            ok = 1 if 200 <= status < 400 else 0
            LATENCY.labels(name).observe(time.perf_counter() - t0)
            UP.labels(name).set(ok)
            REQ_TOTAL.labels(name, status_class).inc()
            return ok
    except Exception as e:
        LATENCY.labels(name).observe(time.perf_counter() - t0)
        UP.labels(name).set(0)
        REQ_TOTAL.labels(name, status_class).inc()
        logging.warning(f"{name}: error {e}")
        return 0

async def loop():
    timeout = ClientTimeout(total=10)
    async with ClientSession(timeout=timeout) as session:
        while True:
            targets = load_targets()
            tasks = [probe(session, n, u) for n,u in targets]
            if tasks:
                await asyncio.gather(*tasks)
            await asyncio.sleep(INTERVAL)

if __name__ == '__main__':
    start_http_server(PORT)
    loop_task = asyncio.get_event_loop().create_task(loop())
    for sig in (signal.SIGINT, signal.SIGTERM):
        asyncio.get_event_loop().add_signal_handler(sig, loop_task.cancel)
    try:
        asyncio.get_event_loop().run_until_complete(loop_task)
    except asyncio.CancelledError:
        pass