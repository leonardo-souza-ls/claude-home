#!/usr/bin/env python3
"""Read or set Orca's Claude agent command (Settings > Agents > Claude > Command) with Orca CLOSED.

Orca 'local-default' profile keeps settings in profile-state.db (sqlite):
  profile_state_documents row domain='settings': payload = JSON text (compact, ensure_ascii=False),
  content_hash = sha256(payload), revision = global revision, updated_at = epoch ms.
  profile_state_meta key='revision' = highest revision.
The key is settings.agentCmdOverrides.claude.

usage: orca-claude-command.py DB get
       orca-claude-command.py DB set COMMAND BACKUP_FILE
       orca-claude-command.py DB clear BACKUP_FILE
Exit: 0 done, 3 layout not as expected (do it by hand in Orca), 1 error.
"""
import hashlib, json, sqlite3, sys, time


def die(code, msg):
    print(msg)
    sys.exit(code)


def load(con):
    row = con.execute(
        "select payload, content_hash from profile_state_documents where domain='settings'").fetchone()
    if row is None:
        die(3, "no settings row in profile_state_documents")
    payload, h = row
    if hashlib.sha256(payload.encode()).hexdigest() != h:
        die(3, "settings content_hash is not sha256(payload): unknown format")
    d = json.loads(payload)
    if json.dumps(d, separators=(",", ":"), ensure_ascii=False) != payload:
        die(3, "settings payload does not round-trip: unknown format")
    if not isinstance(d.get("agentCmdOverrides"), dict):
        die(3, "settings.agentCmdOverrides missing or not an object")
    return d


def main():
    if len(sys.argv) < 3:
        die(1, __doc__)
    db, op = sys.argv[1], sys.argv[2]
    con = sqlite3.connect(db, timeout=5, isolation_level=None)
    if op == "get":
        print(load(con)["agentCmdOverrides"].get("claude", ""))
        return
    if op not in ("set", "clear"):
        die(1, __doc__)
    value = sys.argv[3] if op == "set" else None
    backup = sys.argv[4] if op == "set" else sys.argv[3]
    con.execute("BEGIN IMMEDIATE")  # fails if anything else holds the DB
    d = load(con)
    cur = d["agentCmdOverrides"].get("claude")
    if cur == value or (value is None and cur is None):
        con.execute("ROLLBACK")
        print("unchanged")
        return
    con.execute("ROLLBACK")
    bk = sqlite3.connect(backup)
    con.backup(bk)
    bk.close()
    con.execute("BEGIN IMMEDIATE")
    d = load(con)
    if value is None:
        d["agentCmdOverrides"].pop("claude", None)
    else:
        d["agentCmdOverrides"]["claude"] = value
    payload = json.dumps(d, separators=(",", ":"), ensure_ascii=False)
    rev = int(con.execute("select value from profile_state_meta where key='revision'").fetchone()[0])
    rev = max(rev, con.execute("select max(revision) from profile_state_documents").fetchone()[0]) + 1
    con.execute(
        "update profile_state_documents set payload=?, content_hash=?, revision=?, updated_at=? where domain='settings'",
        (payload, hashlib.sha256(payload.encode()).hexdigest(), rev, int(time.time() * 1000)))
    con.execute("update profile_state_meta set value=? where key='revision'", (str(rev),))
    con.execute("COMMIT")
    got = load(con)["agentCmdOverrides"].get("claude")
    if got != value:
        die(1, f"read-back mismatch: {got!r}")
    print(f"set (revision {rev})" if value else f"cleared (revision {rev})")


main()
