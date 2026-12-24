"""export_from_postgres asks for the password libpq actually sends (NEEDS-YOU #93).

The docs used to say POSTGRES_PASSWORD, which the script only checked for
presence and never sent. The presence check now follows libpq: PGPASSWORD or a
pgpass file, each with PGUSER, or DATABASE_URL. No database is opened and no value is printed.
"""
from __future__ import annotations

import importlib.util
import os

import pytest

pytest.importorskip("psycopg2")

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCRIPTS = os.path.join(ROOT, "scripts")
CRED_VARS = ("DATABASE_URL", "PGPASSWORD", "PGPASSFILE", "POSTGRES_PASSWORD")


@pytest.fixture
def exp(monkeypatch, tmp_path):
    for k in CRED_VARS:
        monkeypatch.delenv(k, raising=False)
    monkeypatch.setenv("PGUSER", "a_reader")
    # Point every default pgpass location at an empty temp dir.
    monkeypatch.setenv("APPDATA", str(tmp_path / "appdata"))
    monkeypatch.setenv("HOME", str(tmp_path / "home"))
    monkeypatch.setenv("USERPROFILE", str(tmp_path / "home"))
    monkeypatch.syspath_prepend(SCRIPTS)
    spec = importlib.util.spec_from_file_location(
        "export_from_postgres", os.path.join(SCRIPTS, "export_from_postgres.py"))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    monkeypatch.setattr(mod.prod_guard, "check", lambda *a, **kw: None)
    monkeypatch.setattr(mod.psycopg2, "connect",
                        lambda *a, **kw: pytest.fail("connected without credentials"))
    return mod


def test_no_credentials_exits_before_connecting_and_names_pgpassword(exp, capsys):
    with pytest.raises(SystemExit):
        exp.export()
    err = capsys.readouterr().err
    assert "PGPASSWORD" in err
    assert "POSTGRES_PASSWORD" not in err


def test_postgres_password_alone_is_not_a_credential(exp, monkeypatch):
    monkeypatch.setenv("POSTGRES_PASSWORD", "unused")
    assert exp.has_credentials() is False


def test_pgpassword_is_a_credential(exp, monkeypatch):
    monkeypatch.setenv("PGPASSWORD", "x")
    assert exp.has_credentials() is True


def test_a_password_without_a_user_is_not_a_credential_and_no_user_is_guessed(exp, monkeypatch, capsys):
    monkeypatch.delenv("PGUSER")
    monkeypatch.setenv("PGPASSWORD", "x")
    assert exp.has_credentials() is False
    assert "@" not in exp.DB_URL
    with pytest.raises(SystemExit):
        exp.export()
    assert "PGUSER" in capsys.readouterr().err


def test_pgpassfile_is_a_credential(exp, monkeypatch, tmp_path):
    f = tmp_path / "pgpass"
    f.write_text("*:*:*:*:x\n")
    monkeypatch.setenv("PGPASSFILE", str(f))
    assert exp.has_credentials() is True


def test_a_missing_pgpassfile_is_not(exp, monkeypatch, tmp_path):
    monkeypatch.setenv("PGPASSFILE", str(tmp_path / "absent"))
    assert exp.has_credentials() is False


def test_default_pgpass_location_is_a_credential(exp, monkeypatch, tmp_path):
    if os.name == "nt":
        f = tmp_path / "appdata" / "postgresql" / "pgpass.conf"
    else:
        f = tmp_path / "home" / ".pgpass"
    f.parent.mkdir(parents=True)
    f.write_text("*:*:*:*:x\n")
    assert exp.has_credentials() is True


def test_windows_without_appdata_does_not_read_a_cwd_relative_pgpass(exp, monkeypatch, tmp_path):
    monkeypatch.setattr(exp.os, "name", "nt")
    monkeypatch.delenv("APPDATA", raising=False)
    (tmp_path / "postgresql").mkdir()
    (tmp_path / "postgresql" / "pgpass.conf").write_text("*:*:*:*:x\n")
    monkeypatch.chdir(tmp_path)
    assert exp._pgpass_file() is None
    assert exp.has_credentials() is False


def test_empty_pgpassword_is_not_a_credential(exp, monkeypatch):
    monkeypatch.setenv("PGPASSWORD", "")
    assert exp.has_credentials() is False


def test_database_url_is_a_credential_and_an_empty_one_is_not(exp, monkeypatch):
    monkeypatch.setenv("DATABASE_URL", "")
    assert exp.has_credentials() is False
    monkeypatch.setenv("DATABASE_URL", "postgresql://invalid.invalid:1/db")
    assert exp.has_credentials() is True
