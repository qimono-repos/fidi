# Python with uv

A script that needs packages says so itself, in a comment at the top
([inline script metadata](https://docs.astral.sh/uv/guides/scripts/)):

```python
# /// script
# requires-python = ">=3.12"
# dependencies = ["qiskit==2.6.3"]
# ///
```

Then one command works on a laptop and in CI, and uv makes the environment:

```sh
uv run lab/iron-pair/iron_pair.py
```

## Why

The version lives in one place. With `pip install qiskit==2.6.3` in the workflow, the
number was written in the CI file, in the script and in its README, and each one could
drift alone.

## In GitHub Actions

Use [astral-sh/setup-uv](https://github.com/astral-sh/setup-uv), pinned to a commit, with
the version in a comment. uv finds or downloads the Python that the script asks for, so
`actions/setup-python` is not needed.

The metadata pins Qiskit. The packages Qiskit brings are resolved on each run;
`uv lock --script` pins those too, when a result depends on them.

## A project with a pyproject.toml

[ARANGXU](../arangxu/README.md) commits `uv.lock`: exact versions and hashes, for every
platform. CI runs `uv run --locked`, which fails when the lock and `pyproject.toml` disagree.
To change a version, edit `pyproject.toml`, run `uv lock`, and commit both.

## Follow the trail

- [The Iron Pair](iron-pair.md): the first script here that works this way.
- [Fix records](fixes/index.md): what a wrong Qiskit version does to you.
