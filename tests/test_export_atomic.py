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
    monkeypatch.setenv("DATABASE_URL", "postgresql://invalid.invalid:1/db")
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


def test_first_run_without_existing_export(monkeypatch, tmp_path):
    exp = _load(monkeypatch, tmp_path, FakeCursor())
    exp.export()
    assert _tables(exp.OUT) == set(exp.EXPORTS)
    con = sqlite3.connect(str(exp.OUT))
    assert con.execute("SELECT COUNT(*) FROM product_master").fetchone()[0] == 2
    con.close()
    assert not (tmp_path / "out.db.bak").exists()


def test_stale_partial_and_old_backup_are_replaced(monkeypatch, tmp_path):
    exp = _load(monkeypatch, tmp_path, FakeCursor())
    (tmp_path / "out.partial.db").write_bytes(b"junk from a crashed run")
    _make_existing(tmp_path / "out.db.bak")
    _make_existing(exp.OUT)
    con = sqlite3.connect(str(exp.OUT))
    con.execute("UPDATE marker SET v = 'previous'")
    con.commit()
    con.close()
    exp.export()
    assert _tables(exp.OUT) == set(exp.EXPORTS)
    con = sqlite3.connect(str(tmp_path / "out.db.bak"))
    assert con.execute("SELECT v FROM marker").fetchone()[0] == "previous"
    con.close()


def test_wal_sidecars_move_with_the_backup(monkeypatch, tmp_path):
    exp = _load(monkeypatch, tmp_path, FakeCursor())
    _make_existing(exp.OUT)
    (tmp_path / "out.db-wal").write_bytes(b"stale wal")
    (tmp_path / "out.db-shm").write_bytes(b"stale shm")
    exp.export()
    assert not (tmp_path / "out.db-wal").exists()
    assert not (tmp_path / "out.db-shm").exists()
    assert (tmp_path / "out.db.bak-wal").read_bytes() == b"stale wal"
    assert _tables(exp.OUT) == set(exp.EXPORTS)
