"""render.py PAGE.html OUTDIR WIDTH HEIGHT SAMPLES COUNT|f,f,f [--motion FILE] [--cpu]  -> OUTDIR/0000.jpg ...
COUNT = all frames 0..COUNT-1, skips finished ones. --motion FILE writes motion.json for the checks.
PAGE offers init(w,h) and frame(i,samples) -> base64 jpg.
Browser selection: PW_MODE=auto|system|bundled|chrome (default auto), CHROME_PATH overrides the executable.
On Android the Playwright Node driver is started under Linux compat (shim) and uses the system Chromium.
"""
import sys, os, json, base64, time, functools, threading, http.server, shutil, tempfile


def setup_android_playwright():
    if sys.platform != "android":
        return
    shim = os.path.join(tempfile.gettempdir(), "pw-platform-shim.cjs")
    with open(shim, "w") as f:
        f.write("try{Object.defineProperty(process,'platform',{value:'linux',configurable:true})}catch(e){}\n")
    node = shutil.which("node")
    if node:
        os.environ.setdefault("PLAYWRIGHT_NODEJS_PATH", node)
    opts = os.environ.get("NODE_OPTIONS", "")
    if shim not in opts:
        os.environ["NODE_OPTIONS"] = (opts + " --require=" + shim).strip()
    os.environ.setdefault("PLAYWRIGHT_HOST_PLATFORM_OVERRIDE", "ubuntu24.04-arm64")
    os.environ.setdefault("PW_MODE", "system")


setup_android_playwright()
from playwright.sync_api import sync_playwright

cpu = "--cpu" in sys.argv
A = [a for a in sys.argv[1:] if a != "--cpu"]
motion = None
if "--motion" in A[:-1]:
    i = A.index("--motion")
    motion = A[i + 1]
    del A[i:i + 2]
if len(A) != 6:
    sys.exit(__doc__)
page, out, w, h, n = os.path.abspath(A[0]), A[1], *map(int, A[2:5])
whole = "," not in A[5]
fr = range(int(A[5])) if whole else [int(x) for x in A[5].split(",") if x]
os.makedirs(out, exist_ok=True)


class Q(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a):
        pass


srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Q, directory=os.path.dirname(page)))
threading.Thread(target=srv.serve_forever, daemon=True).start()

mode = os.environ.get("PW_MODE", "auto")
if mode == "auto":
    mode = "system" if sys.platform == "android" else "chrome"


def browser_candidates():
    chrome = os.environ.get("CHROME_PATH")
    sys_chromium = shutil.which("chromium-browser") or shutil.which("chromium") or shutil.which("google-chrome") or shutil.which("google-chrome-stable")
    if mode == "system":
        yield {"executable_path": chrome or sys_chromium or shutil.which("google-chrome") or "/usr/bin/google-chrome"}
    elif mode == "chrome":
        yield {"channel": "chrome"}
    elif mode == "bundled":
        yield {}
    else:  # auto: try bundled first, then chrome, then system chromium
        yield {}
        yield {"channel": "chrome"}
        if sys_chromium:
            yield {"executable_path": sys_chromium}


with sync_playwright() as p:
    if os.environ.get("PW_CPU_ARGS"):
        args = os.environ["PW_CPU_ARGS"].split()
    elif cpu and sys.platform != "android":
        args = ["--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--disable-gpu-watchdog",
                "--enable-webgl", "--ignore-gpu-blocklist", "--disable-dev-shm-usage"]
    elif sys.platform == "android":
        # System Chromium on Android already uses ANGLE/SwiftShader over Vulkan; forcing use-angle=swiftshader loses WebGL2.
        args = ["--use-gl=angle", "--use-angle=swiftshader-webgl", "--ignore-gpu-blocklist",
                "--enable-unsafe-swiftshader", "--enable-webgl", "--disable-dev-shm-usage", "--disable-gpu-watchdog"]
    else:
        args = ["--use-angle=" + ("metal" if sys.platform == "darwin" else "vulkan"), "--enable-gpu",
                "--ignore-gpu-blocklist", "--force_high_performance_gpu", "--disable-gpu-watchdog"]
    if sys.platform == "android" or (hasattr(os, "geteuid") and os.geteuid() == 0):
        args.append("--no-sandbox")
    args += os.environ.get("PW_EXTRA_ARGS", "").split()
    b = None
    errs = []
    headless = os.environ.get("PW_HEADLESS", "1") != "0"
    for cand in browser_candidates():
        try:
            b = p.chromium.launch(headless=headless, args=args, **cand)
            break
        except Exception as e:
            errs.append(f"{cand}: {str(e).splitlines()[0][:200]}")
    if b is None:
        sys.exit("Could not start a browser. Tried:\n  " + "\n  ".join(errs) +
                 "\nSet CHROME_PATH to a Chromium/Chrome binary, or run `python -m playwright install chromium` and set PW_MODE=bundled.")
    pg = b.new_page()
    pg.set_default_timeout(0)
    noise = lambda m: "GPU stall" in m.text or "voice.words.json" in m.location.get("url", "")   # a film without a voice is fine
    pg.on("console", lambda m: noise(m) or print("console", m.text[:1500], flush=True))
    pg.on("pageerror", lambda e: print("pageerror", str(e)[:1500], flush=True))
    pg.goto(f"http://127.0.0.1:{srv.server_port}/{os.path.basename(page)}")
    t = time.time()
    print(pg.evaluate("([w,h])=>init(w,h)", [w, h]), f"init {time.time()-t:.1f}s", flush=True)
    if motion:
        with open(motion, "w", encoding="utf-8") as o:
            json.dump(pg.evaluate("n=>motion(n)", len(fr) if whole else 0), o)
    t = time.time()
    k = 0
    for f in fr:
        path = f"{out}/{f:04d}.jpg"
        if whole and os.path.exists(path):
            continue
        data = base64.b64decode(pg.evaluate("([f,n])=>frame(f,n)", [f, n]))
        with open(path + ".tmp", "wb") as o:
            o.write(data)
        os.replace(path + ".tmp", path)
        k += 1
        if k % 25 == 0:
            print(f, f"{(time.time()-t)/k:.2f}s/frame", flush=True)
    print(f"done {k} frames {(time.time()-t)/max(k,1):.2f}s/frame", flush=True)
    b.close()
