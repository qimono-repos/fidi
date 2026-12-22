# Jupyter on localhost only. Password hash lives in ~/.secrets/jupyter_auth.py.
c = get_config()  # noqa: F821

c.ServerApp.ip = "127.0.0.1"
c.ServerApp.port = 5005
c.ServerApp.port_retries = 0
c.ServerApp.open_browser = False

def _load_local_jupyter_auth(c):
    from pathlib import Path
    auth_path = Path.home() / ".secrets" / "jupyter_auth.py"
    if not auth_path.is_file():
        return
    ns = {"c": c, "get_config": get_config}  # noqa: F821
    code = compile(auth_path.read_text(encoding="utf-8"), str(auth_path), "exec")
    exec(code, ns, ns)  # noqa: S102

_load_local_jupyter_auth(c)
