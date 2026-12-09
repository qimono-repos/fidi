"""Thin wrapper over scipy.optimize.minimize that records an energy trace."""

from __future__ import annotations

from typing import Callable

import numpy as np
from scipy.optimize import minimize as _minimize

OPTIMIZERS = ("COBYLA", "Nelder-Mead")


def minimize(fun: Callable[[np.ndarray], float], x0, *, method: str = "COBYLA",
             maxiter: int = 500, starts: int = 1, seed: int = 7) -> dict:
    """Minimize ``fun`` from ``x0`` plus ``starts - 1`` seeded random restarts.

    Returns the best parameters, value, total evaluations and the trace of
    ``[evaluation, value]`` over every start.
    """
    if method not in OPTIMIZERS:
        raise ValueError(f"optimizer must be one of {OPTIMIZERS}")
    rng = np.random.default_rng(seed)
    trace: list[list[float]] = []

    def wrapped(x):
        v = float(fun(np.asarray(x, dtype=float)))
        trace.append([len(trace) + 1, v])
        return v

    x0 = np.atleast_1d(np.asarray(x0, dtype=float))
    best = None
    for k in range(max(1, starts)):
        start = x0 if k == 0 else rng.uniform(-np.pi, np.pi, size=x0.shape)
        opts = {"maxiter": maxiter}
        if method == "COBYLA":
            opts["rhobeg"] = 0.5
        res = _minimize(wrapped, start, method=method, options=opts)
        if best is None or res.fun < best.fun:
            best = res
    return {
        "x": np.asarray(best.x, dtype=float),
        "fun": float(best.fun),
        "evaluations": len(trace),
        "trace": trace,
        "success": bool(best.success),
        "message": str(best.message),
    }
