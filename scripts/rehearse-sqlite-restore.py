"""Exercise the pilot's SQLite and private photo restore in a disposable directory."""
import hashlib
import shutil
import sqlite3
import tempfile
from contextlib import closing
from pathlib import Path

BACKEND = Path(__file__).resolve().parents[1] / "backend"


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").digest()


def manifest(root):
    return {path.relative_to(root): digest(path)
            for path in root.rglob("*") if path.is_file()}


def rehearse(backend=BACKEND):
    database = backend / "database/database.sqlite"
    originals = backend / "storage/app/private/contributions"
    with tempfile.TemporaryDirectory(prefix="sajdaway-reprise-") as directory:
        base = Path(directory).resolve()
        backup = base / "backup"
        backup.mkdir()
        with closing(sqlite3.connect(database.as_uri() + "?mode=ro", uri=True)) as source:
            with closing(sqlite3.connect(backup / "db.sqlite")) as snapshot:
                source.backup(snapshot)
        photos = backup / "contributions"
        if originals.exists():
            shutil.copytree(originals, photos)
        expected_media = manifest(originals)
        restored = base / "restored"
        shutil.copytree(backup, restored)
        if manifest(restored / "contributions") != expected_media:
            raise ValueError("Empreinte média différente")
        if digest(restored / "db.sqlite") != digest(backup / "db.sqlite"):
            raise ValueError("Empreinte SQLite différente")
        with closing(sqlite3.connect(restored / "db.sqlite")) as db:
            if db.execute("pragma integrity_check").fetchall() != [("ok",)]:
                raise ValueError("Base restaurée incohérente")
            if db.execute("pragma foreign_key_check").fetchone():
                raise ValueError("Relation invalide")
            photos = db.execute("select path, size from mosque_contribution_photos").fetchall()
            for relative, size in photos:
                path = (restored / relative).resolve()
                if not path.is_relative_to(restored / "contributions") or path.stat().st_size != size:
                    raise ValueError("Original référencé absent ou incomplet")
            tables = db.execute("select count(*) from sqlite_master where type='table'").fetchone()[0]
        print(f"Restauration réussie : {tables} tables, {len(expected_media)} fichiers privés, "
              f"{len(photos)} photos référencées.")


if __name__ == "__main__":
    rehearse()
