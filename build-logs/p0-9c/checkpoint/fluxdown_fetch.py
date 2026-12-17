"""Download one URL through the local FluxDown aria2-compatible RPC.

Run with the Windows Python interpreter.  Request JSON: {url, dir, out}.
Prints progress and exits nonzero on failure.
"""
import json
import os
import sys
import time
import urllib.request
from pathlib import Path

token_path = Path(os.environ['LOCALAPPDATA']) / 'FluxDown' / 'daemon.token'
token = token_path.read_text().strip()
rpc_url = 'http://127.0.0.1:17800/jsonrpc'


def rpc(method, params, timeout=30):
    data = json.dumps({'jsonrpc': '2.0', 'id': 1, 'method': method, 'params': params}).encode()
    req = urllib.request.Request(rpc_url, data=data, headers={
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ' + token,
    })
    with urllib.request.urlopen(req, timeout=timeout) as response:
        return json.loads(response.read().decode())


def main():
    if len(sys.argv) != 2:
        raise SystemExit('usage: fluxdown_fetch.py request.json')
    req = json.loads(Path(sys.argv[1]).read_text(encoding='utf-8'))
    url, directory, out = req['url'], req['dir'], req['out']
    Path(directory).mkdir(parents=True, exist_ok=True)
    target = Path(directory) / out
    if target.exists():
        target.unlink()
    added = rpc('aria2.addUri', [[url], {'dir': directory, 'out': out}])
    if 'result' not in added:
        print('FluxDown addUri failed:', added.get('error'))
        return 1
    gid = added['result']
    print('gid', gid, 'out', out, flush=True)
    deadline = time.time() + req.get('timeout', 1800)
    last = None
    while time.time() < deadline:
        st = rpc('aria2.tellStatus', [gid, ['status', 'completedLength', 'totalLength', 'errorMessage', 'files']])
        if 'result' not in st:
            print('tellStatus error:', st.get('error'), flush=True)
            time.sleep(2)
            continue
        r = st['result']
        status = r.get('status')
        done = r.get('completedLength', '0')
        total = r.get('totalLength', '0')
        if status != last or status in ('active', 'waiting'):
            print(f'[{time.strftime("%H:%M:%S")}] {status} {done}/{total}', flush=True)
        last = status
        if status == 'complete':
            break
        if status in ('error', 'removed'):
            print('download failed:', r.get('errorMessage'), flush=True)
            return 1
        time.sleep(1)
    else:
        print('timeout waiting for FluxDown task', gid, flush=True)
        return 2
    if not target.is_file() or target.stat().st_size == 0:
        print('downloaded file missing or empty:', target, flush=True)
        return 3
    print('complete', target, target.stat().st_size, flush=True)
    # Note: do not call aria2.remove/removeDownloadResult here; the installed
    # FluxDown agent has been observed to crash after removing a completed task.
    return 0


if __name__ == '__main__':
    sys.exit(main())
