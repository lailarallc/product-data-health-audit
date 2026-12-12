"""export_from_postgres swaps the new SQLite export in only when it is complete.

01_load_raw.R reads data/cinderhaven_product_master.db. A failure part-way
through the export must leave the existing export in place, not a half-written
file with the good copy moved to .bak. No database is opened: psycopg2.connect
is replaced by a fake cursor.
"""
from __future__ import annotations

import importlib.util
import os
import sqlite3

import pytest

pytest.importorskip("psycopg2")

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCRIPTS = os.path.join(ROOT, "scripts")


class FakeCursor:
    def __init__(self, fail_on=None):
        self.fail_on = fail_on
        self.description = None
        self._rows = []

    def execute(self, query):
        if self.fail_on and self.fail_on in query:
            raise RuntimeError("connection lost")
        self.description = [("a",), ("b",)]
        self._rows = [(1, "x"), (2, "y")]

    def fetchmany(self, n):
        rows, self._rows = self._rows, []
        return rows


class FakeConn:
    def __init__(self, cur):
        self.cur = cur

    def set_session(self, **kw):
        pass

    def cursor(self):
        return self.cur

    def close(self):
        pass


def _load(monkeypatch, tmp_path, cur):
    monkeypatch.setenv("DATABASE_URL", "postgresql://localhost:5432/db")
    monkeypatch.syspath_prepend(SCRIPTS)
    spec = importlib.util.spec_from_file_location(
        "export_from_postgres", os.path.join(SCRIPTS, "export_from_postgres.py"))
    exp = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(exp)
    monkeypatch.setattr(exp, "OUT", tmp_path / "out.db")
    monkeypatch.setattr(exp.prod_guard, "check", lambda *a, **kw: None)
    monkeypatch.setattr(exp.psycopg2, "connect", lambda *a, **kw: FakeConn(cur))
    return exp


def _make_existing(path):
    con = sqlite3.connect(str(path))
    con.execute("CREATE TABLE marker (v TEXT)")
    con.execute("INSERT INTO marker VALUES ('old')")
    con.commit()
    con.close()


def _tables(path):
    con = sqlite3.connect(str(path))
    names = {r[0] for r in con.execute("SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'")}
    con.close()
    return names


def test_failure_midway_keeps_existing_export(monkeypatch, tmp_path):
    exp = _load(monkeypatch, tmp_path, FakeCursor(fail_on="raw.promotions"))
    _make_existing(exp.OUT)
    with pytest.raises(RuntimeError):
        exp.export()
    assert _tables(exp.OUT) == {"marker"}
    assert not (tmp_path / "out.db.bak").exists()
    assert not (tmp_path / "out.partial.db").exists()


def test_success_replaces_export_and_keeps_backup(monkeypatch, tmp_path):
    exp = _load(monkeypatch, tmp_path, FakeCursor())
    _make_existing(exp.OUT)
    exp.export()
    assert _tables(exp.OUT) == set(exp.EXPORTS)
    assert _tables(tmp_path / "out.db.bak") == {"marker"}
    assert not (tmp_path / "out.partial.db").exists()
