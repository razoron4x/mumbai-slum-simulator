"""Upload every PNG under the given folders to Roblox as Image assets (Open Cloud Assets API).

  py tools/upload_assets.py --key-file <file with the API key> --user <userId> --ids assets/ids.json <folder> [<folder> ...]

The key is read from the file and only ever sent in the x-api-key header; it is never printed.
Resumable: names already in ids.json are skipped, and ids.json is rewritten after every success.
"""
import argparse, json, os, sys, time, uuid, urllib.request, urllib.error

API = "https://apis.roblox.com/assets/v1/"


def call(req, tries=5):
    for i in range(tries):
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                return json.loads(r.read().decode("utf-8"))
        except urllib.error.HTTPError as e:
            body = e.read().decode("utf-8", "replace")[:300]
            if e.code in (429, 500, 502, 503) and i < tries - 1:
                time.sleep(4 * (i + 1))
                continue
            raise RuntimeError("HTTP %d: %s" % (e.code, body))
        except urllib.error.URLError as e:
            if i < tries - 1:
                time.sleep(4 * (i + 1))
                continue
            raise RuntimeError(str(e.reason))


def create(key, user, name, path):
    boundary = "----msb" + uuid.uuid4().hex
    meta = json.dumps({
        "assetType": "Image", "displayName": name[:50], "description": "Mumbai Slum to Billionaire art",
        "creationContext": {"creator": {"userId": str(user)}},
    })
    with open(path, "rb") as f:
        data = f.read()
    body = b"".join([
        ("--%s\r\nContent-Disposition: form-data; name=\"request\"\r\n\r\n%s\r\n" % (boundary, meta)).encode(),
        ("--%s\r\nContent-Disposition: form-data; name=\"fileContent\"; filename=\"%s.png\"\r\nContent-Type: image/png\r\n\r\n" % (boundary, name)).encode(),
        data, ("\r\n--%s--\r\n" % boundary).encode(),
    ])
    req = urllib.request.Request(API + "assets", data=body, method="POST", headers={
        "x-api-key": key, "Content-Type": "multipart/form-data; boundary=" + boundary,
    })
    op = call(req)
    path_ = op.get("path") or ("operations/" + op.get("operationId", ""))
    for _ in range(40):
        if op.get("done"):
            break
        time.sleep(1.5)
        op = call(urllib.request.Request(API + path_, headers={"x-api-key": key}))
    if not op.get("done"):
        raise RuntimeError("operation timed out: " + path_)
    resp = op.get("response") or {}
    if not resp.get("assetId"):
        raise RuntimeError("no assetId: " + json.dumps(op)[:300])
    state = (resp.get("moderationResult") or {}).get("moderationState", "")
    return int(resp["assetId"]), state


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--key-file", required=True)
    ap.add_argument("--user", required=True)
    ap.add_argument("--ids", required=True)
    ap.add_argument("--limit", type=int, default=0)
    ap.add_argument("folders", nargs="+")
    a = ap.parse_args()
    raw = open(a.key_file, "rb").read()
    for enc in ("utf-8-sig", "utf-16"):
        try:
            key = raw.decode(enc).strip()
            if key and "\x00" not in key:
                break
        except UnicodeError:
            key = ""
    if len(key) < 20:
        sys.exit("key file looks empty")
    ids = json.load(open(a.ids)) if os.path.exists(a.ids) else {}
    todo = []
    for folder in a.folders:
        for fn in sorted(os.listdir(folder)):
            if fn.lower().endswith(".png") and fn[:-4] not in ids:
                todo.append((fn[:-4], os.path.join(folder, fn)))
    if a.limit:
        todo = todo[: a.limit]
    print("to upload: %d (already have %d)" % (len(todo), len(ids)))
    failed = 0
    for n, (name, path) in enumerate(todo, 1):
        try:
            asset, state = create(key, a.user, name, path)
            ids[name] = asset
            with open(a.ids, "w") as f:
                json.dump(ids, f, indent=1, sort_keys=True)
            print("%d/%d %s -> %d %s" % (n, len(todo), name, asset, state))
        except RuntimeError as e:
            failed += 1
            print("%d/%d %s FAILED: %s" % (n, len(todo), name, e))
            if failed >= 5:
                sys.exit("stopping after 5 failures")
        time.sleep(0.4)
    print("done: %d ids, %d failed" % (len(ids), failed))


if __name__ == "__main__":
    main()
