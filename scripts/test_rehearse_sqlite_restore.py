"""Exercise private-media recovery even when the pilot database has no uploads."""
import runpy
import sqlite3
import tempfile
import unittest
from contextlib import closing
from pathlib import Path

rehearse = runpy.run_path(str(Path(__file__).with_name("rehearse-sqlite-restore.py")))["rehearse"]


class RestoreTest(unittest.TestCase):
    def test_referenced_original_is_required(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / "database").mkdir()
            with closing(sqlite3.connect(root / "database/database.sqlite")) as db:
                db.execute("create table mosque_contribution_photos(path text, size integer)")
                db.execute("insert into mosque_contribution_photos values ('contributions/1/test', 3)")
                db.commit()
            photo = root / "storage/app/private/contributions/1/test"
            photo.parent.mkdir(parents=True)
            photo.write_bytes(b"abc")
            rehearse(root)
            photo.unlink()
            with self.assertRaises(FileNotFoundError):
                rehearse(root)


if __name__ == "__main__":
    unittest.main()
