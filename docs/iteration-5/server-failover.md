# Server restart, backup restoration and failover rehearsal (P21)

Owner: ishlove77 · 2026-11-28 · branch `feat/iter5-failover` · plan: P6 "GymRats P6 텔레메트리·서버 복구 계획"
(shared doc, 2026-11-24 draft: RTO 30 min and RPO 24 h are drafts until P3 confirms them)
Update 2026-11-29: the static IP failover (5) was rehearsed on a temporary instance; see 5.
Update 2026-11-28: the PM confirmed RTO 30 min and RPO 24 h for beta; the health check and the backup off the
server are in `server-health-backup.md`.

The task: from the P6 plan, restart the API and battle processes, rehearse a backup restoration and a manual
failover in a separate environment, and record the detection and recovery times, the time of the restored data,
and whether existing history, a new login, matching and result saving work. The results go to the PM before beta.

## What was run where

| # | Rehearsal (P6 checklist) | Where | Decided by |
|---|---|---|---|
| 1 | API restart | team server, production `gymrats-api`, 0 live connections | user, 2026-11-28 |
| 2 | Battle server restart | team server, production `gymrats-battle`, 0 live connections | user |
| 3 | Unresponsive process detection | separate environment on the team server (below) | user |
| 4 | DB backup restoration, then history, login, matching, results, a battle cut by a crash | separate environment on the team server | user |
| 5 | Static IP failover | temporary instance from a snapshot, with its own new static IP, 2026-11-29 (below) | user |

**Separate environment:** `/srv/gymrats/rehearsal-p21/` on the team server: a copy of the deployed API code
(`/srv/gymrats/backend`, same virtualenv), the latest DB backup restored into its own SQLite file, gunicorn on
`127.0.0.1:8100` (2 workers, as production) and the deployed battle server binary on `127.0.0.1:8180`, wired to
each other as production is (`BATTLE_AUTH_URL`, `BATTLE_RESULTS_URL`). Secrets came from `/srv/gymrats/.env`
in the shell only (never printed); `DATABASE_URL` pointed at the rehearsal file, and the script stopped unless
Django reported that file. No port was opened; nginx, the production database and the production services were not
changed. Test accounts and battles were written to the rehearsal database only. The folder was deleted afterwards.
It shares the machine, so it does not show a machine failure; that is rehearsal 5.

## 1–2. Restarts on the team server (2026-11-28 08:26 UTC)

| | API `gymrats-api` | Battle server `gymrats-battle` |
|---|---:|---:|
| Restart issued | 08:26:43.134Z | 08:26:54.650Z |
| `systemctl restart` returned | 255 ms | 31 ms |
| Healthy again on the machine | 756 ms (`:8000/health`) | 153 ms (`:8080/health`) |
| Healthy through nginx | 772 ms (`/api/health`) | 167 ms (wss without a token → 401) |
| After | active, `NRestarts` 0; `https://52.78.38.225/api/health` 200 from outside | active, `NRestarts` 0 |
| Target (P6 draft) | 5 min | 5 min, a cut battle must not break records |

Live connections before each restart: 0. What a restart does to a battle in progress was checked in the separate
environment (4), not on production, so no test battle was left in the production database.

## 3. Unresponsive process detection

At this rehearsal (11-28 morning) production had no detector for a process that is alive but does not answer: both
units restart only when the process exits (`Restart=on-failure`, 3 s), and the P6 health-check timer was not
installed. It was installed on 11-28 at 16:35Z (`server-health-backup.md`). The rehearsal froze the separate environment's API (SIGSTOP on the gunicorn master and
both workers) and ran a watcher that follows the P6 rule: `GET /health` with a 5 s limit, then 60 s of sleep (so failed checks came 65 s
apart), and after 3 failures in a row it restarts only that service.

| Time (UTC) | Event |
|---|---|
| 08:59:13.155 | API frozen; `/health` no longer answers (curl 000) |
| 08:59:22.187 | check 1 failed |
| 09:00:27.200 | check 2 failed |
| 09:01:32.213 | check 3 failed → API restarted |
| 09:01:33.216 | API healthy again |

Frozen → healthy: **2 min 20 s** (P6 draft target: 3 min). The watcher started 4 s after the freeze. With the same
loop running all along, a freeze just after a passing check is found at +65, +130 and +195 s and the restart takes
about 1 s, so the worst case is about **3 min 16 s**, above the 3 min draft. A systemd timer firing every 60 s
regardless of the check's length would make it about 3 min. The
watcher was a script in the rehearsal folder, not a systemd timer; it was deleted with the folder.

## 4. Backup restoration (separate environment, 2026-11-28 08:42 UTC)

Backup used: `/srv/gymrats/data/backups/gymrats-20261128T052914Z-pre-p11.db` (the latest; taken before the P11
deploy at 05:29:15 UTC). Restored data time: 05:29:15 UTC, about 3 h 13 min before the rehearsal; the newest
battle in it was played at 2026-11-26 06:49:34 UTC.

| Step (from the assumed failure, 08:42:16.086Z) | Elapsed |
|---|---:|
| Code copied | 0.06 s |
| Database restored (SQLite online backup API), `pragma integrity_check` = ok; 65 accounts, 184 battles, 22 online battles | 0.16 s |
| `migrate` (the backup predates `accounts.0006`, `matches.0004`, `matches.0005`), then `migrate --check` clean | 1.55 s |
| API healthy (`:8100/health`) | 2.03 s |
| Battle server healthy (`:8180/health`) | 2.15 s |

Checks on the restored environment:

| Check | Result |
|---|---|
| Existing account's history | the account with the most battles: `GET /matches` 200, 15 items = its 15 rows, 43 ms |
| New sign-up and login | 2 new accounts: sign-up 201, login 200 |
| Matching (main queue, two real accounts) | `match.found` 1 ms after both joined |
| Result saving | 30 s round ended `time_up`; each account's history 200 with 1 row; online battle `finished`, +2 battle rows |
| Battle cut by a crash | battle server killed (SIGKILL) right after the round started (4 s after `match.found`): both clients see the socket close; the online battle stays `active`. Started again (healthy after 0.12 s), it marked the battle `void`, reason `server_restarted`; no battle row was added (the test accounts have 10 rows = 5 finished battles × 2) |

The check script was run four times: the first three stopped on bugs in the script's own client (no keep-alive
ping, no answer to the server's pings while reading the other socket, reused request ids); the numbers above are
the fourth run's. Not checked: Google sign-in (the app's address is fixed to the production IP, so a phone cannot reach the separate
environment; sign-in by id and password was checked instead), friend battles, and the app on a phone.

## 5. Static IP failover (rehearsed 2026-11-29)

On 2026-11-28 this step was skipped on the wrong assumption that only a team admin can use the Lightsail console;
the user owns the AWS account, so it was rehearsed the next day, by the user's decision, in the console of the
user's own browser. To leave production untouched, the replacement got a **new** static IP instead of
`52.78.38.225`; everything else followed the procedure below. Production stayed up throughout (`NRestarts` 0,
`/api/health` 200).

**What this verifies and what it does not.** It verifies building a replacement from a snapshot, restoring the bucket
copy, issuing an IP certificate and serving HTTPS/WSS on the new machine. It does **not** verify moving
`52.78.38.225` itself (detaching it from production and attaching it to the replacement) or the installed app
reaching the replacement: the app's address is fixed to `52.78.38.225`, so the outside checks used a test client
against the new IP. Those need a short maintenance window on production and are **still unverified**. Moving a
static IP is one console action, like the attach measured here (seconds), but the app's reconnect after it was not
measured.

| Step (UTC) | Time | Took |
|---|---|---:|
| Manual snapshot `gymrats-rehearsal-1129` of `gymrats-server` (the disk's first) | 11:54:35 → 12:13:56 | 19 min 21 s |
| **T1**: create instance `gymrats-rehearsal` (2 GB plan, automatic snapshots off) from it | 12:14:30 | |
| Running, SSH up; both timers, the backup run, the certificate timer and both services stopped; `BACKUP_REMOTE` removed from that instance's `.env` | 12:15:20 | 50 s |
| New static IP `gymrats-rehearsal-ip` created and attached | ~12:15:40 | |
| Newest bucket copy fetched (integrity ok), writable as `jinyoung`, `migrate --check` clean, API healthy, then battle server healthy | 12:15:49 → 12:15:57 | 8 s |
| Port 443 added to the instance's firewall (the snapshot brought only 22 and 80) | 12:18:26 | |
| IP certificate issued for the new IP, nginx pointed at it | 12:18:40 → 12:18:53 | 13 s |
| From outside (the Mac), over the new IP | 12:18:57 | |

**T1 → first successful outside request (test client, new IP): 4 min 27 s** (target 30 min, measured to an
installed-app request on `52.78.38.225`, which this run could not make). With the snapshot made after the failure, as
here, 24 min 22 s; in a real failure the newest automatic snapshot (daily, 22:00 KST, 7 kept, on since 11-29)
already exists, so the snapshot time does not count.

Outside checks, all passed: `/api/health` 200, `/battle-health` 200, WSS without a token 401, two new accounts
(sign-up 201, login 200), WSS 101 for both, `match.found` for the same match, `match.start` on both, `match.finished`
(one left: forfeit), and each account's `GET /api/matches` 200 with 1 row. Restored data: the bucket copy taken
11:32:13Z, 22 min before the assumed failure (66 accounts, 208 battles, 42 online battles, none left `active`).

Afterwards the instance and its static IP were deleted in the console; the bucket still held only the production
copy. The manual snapshot was kept until the first automatic snapshot exists.

What the rehearsal adds to the procedure below: the firewall must get 443 (step 5); a machine cannot reach its own
public IP (`curl https://<ip>/battle-health` on the machine gave 000), so step 5's check runs from outside; and with
a different IP than `52.78.38.225`, `ALLOWED_HOSTS` in `.env` needs it (Django answered 400 until it was added),
which a real failover, moving `52.78.38.225`, does not need.

Procedure (P6), with what the rehearsals add:
1. Announce the switch in the team chat.
2. Create an instance from the latest snapshot (or a fresh instance set up as below; code and DB come in step 3). On
   a snapshot both services start at boot (`gymrats-battle` is enabled by `install-battle.sh` and pulls in
   `gymrats-api`), so as soon as it is up run `sudo systemctl stop gymrats-health.timer gymrats-health.service
   gymrats-backup.timer gymrats-backup.service gymrats-battle gymrats-api` and check all six are inactive (the two
   services too: stopping a timer does not stop a run it already started, so a health check in flight could still
   restart a stopped service, and a backup run keeps going; stopping the backup sends one expected "DB backup …
   FAILED: Terminated" alert). The health check (installed on production, so a snapshot brings it) would restart a service stopped for the restore,
   and the backup timer, which catches up a missed run at boot, would upload the snapshot's old data under a new time
   and make it look like the newest copy (see `server-health-backup.md`); after any reboot before step 4, stop them
   again. Otherwise the battle server's one-time start-up recovery runs against the snapshot's database, and a newer
   backup restored after it brings back `active` battles that are never voided; the API's open connections would also
   overlap the restore.
   **A fresh instance first needs what the snapshot would bring:** nginx and `python3-venv` installed; the `gymrats`
   group and the `jinyoung` and `sangwoo` users the units run as, both members of `gymrats`; `/srv/gymrats` with the
   group, and `/srv/gymrats/data` for the database (`sudo install -d -o jinyoung -g gymrats -m 2775
   /srv/gymrats/data`), before anything is restored into it; the API code in `/srv/gymrats/backend` with its `.venv`
   and requirements; `server/deploy/gymrats-api.service` installed and `daemon-reload` (not started);
   `server/deploy/nginx-gymrats-http.conf` installed as `/etc/nginx/sites-available/gymrats`, linked into
   `sites-enabled`, `sites-enabled/default` removed (both claim `default_server`), then `nginx -t` and a reload.
   `install-https.sh` in step 5 expects that site to exist.
3. Put `.env` back (it is not in backups; group `gymrats`, mode 640, as the battle server reads it as `sangwoo`;
   check key names only, and that `DATABASE_URL` is `sqlite:////srv/gymrats/data/gymrats.db`, which is not a
   secret: without it Django falls back to an empty database in the backend folder). **Bring the API up to the
   release in production** if the snapshot is older than the last deploy (the commit is in the deploy notes): copy
   that commit's `server/` into `/srv/gymrats/backend`, install its requirements, reinstall `gymrats-api.service`
   and `daemon-reload` if the unit changed, without starting the service. With both services stopped, restore the
   newest DB backup (on a fresh instance always; on a snapshot if it is newer) from the bucket: `python3
   /srv/gymrats/backend/deploy/db_backup.py --env-file /srv/gymrats/.env list`, then, as `jinyoung`, fetch each
   candidate to its **own** file named after it, never straight over the database and never two to the same path:
   `... fetch <name> /srv/gymrats/data/candidate-<name>.db` (it checks integrity). Choose by **when each copy was
   taken**, not by its contents (row counts and maximum ids cannot show updates to existing rows, such as an accepted
   friend request or a finished battle):
   - Only production's live database makes backups, so up to the failure a copy's name (the time it was taken) orders
     its data. A copy named **after the failure was detected** can only come from a replacement that booted and ran
     the backup before step 2 stopped it (`server-health-backup.md` finding 3); never use one, and delete it from the
     bucket afterwards.
   - Of the copies named before the failure, the newest one is the candidate. Compare its time with the snapshot's
     creation time (Lightsail console, Snapshots): the later of the two wins. Sanity-check the winner with `select
     max(played_at) from matches_match` (it must not be older than the other's).

   Then, with both services stopped:
   - **the snapshot's `gymrats.db` wins:** leave it where it is and delete every `candidate-*.db`;
   - **a fetched candidate wins, on a snapshot:** `mv /srv/gymrats/data/gymrats.db /srv/gymrats/data/gymrats.db.snapshot`,
     then `mv /srv/gymrats/data/candidate-<chosen>.db /srv/gymrats/data/gymrats.db`, and delete the other candidates;
   - **fresh instance** (no `gymrats.db` yet): only `mv /srv/gymrats/data/candidate-<chosen>.db
     /srv/gymrats/data/gymrats.db`, and delete the other candidates.

   Either way, `ls -l /srv/gymrats/data/gymrats.db` must show the file before going on. On a fresh instance, rclone and `/srv/gymrats/rclone.conf` must be set up first
   (`server-health-backup.md`, install steps 1–3).
   The API runs as `jinyoung`, so `/srv/gymrats/data` and the restored `gymrats.db` must be writable by it, as on
   production (both owner `jinyoung`, group `gymrats`; directory 2775, file 644; SQLite writes its journal in the
   directory). Check with `sudo -u jinyoung test -w /srv/gymrats/data && sudo -u jinyoung test -w
   /srv/gymrats/data/gymrats.db`; if it fails (a restore copied as root, say), `sudo chown jinyoung:gymrats` and
   `sudo chmod 2775` the directory and `sudo chown jinyoung:gymrats` plus `sudo chmod 644` the file.
   Only then run **`migrate`** and `migrate --check` with the current code (a backup older than the code needs
   migrations; in 4 three were applied), as `jinyoung` from the backend with the service's environment, which
   systemd loads only for the unit: `cd /srv/gymrats/backend && sudo -u jinyoung bash -c 'set -a; . /srv/gymrats/.env;
   set +a; .venv/bin/python manage.py migrate && .venv/bin/python manage.py migrate --check'` (the secrets stay in
   that shell; Django stops without `DJANGO_SECRET_KEY` and `JWT_SECRET`).
4. Start `gymrats-api` and check its `/health` **before** starting the battle server (start `gymrats-health.timer`
   and `gymrats-backup.timer` again only when both are up; on a fresh instance they do not exist yet, so once both
   services are up first install them as `server-health-backup.md` install steps 1 (the root-owned health script),
   4 and 5 say: the root-owned `health_watch.py`, the four health and backup unit files and `daemon-reload`, then
   `sudo systemctl enable --now gymrats-health.timer gymrats-backup.timer`, and check `ALERT_WEBHOOK_URL`,
   `RCLONE_CONFIG` and `BACKUP_REMOTE` are in `.env` (names only)). Then the battle server: on a
   fresh instance always, and on a snapshot whose battle release is behind, deploy the production commit with
   `server/deploy/install-battle.sh` (run from an upload directory holding that commit's `source.tar`, as the script
   says), which starts it; otherwise `sudo systemctl start gymrats-battle`. Then `sudo nginx -t && sudo systemctl
   reload nginx` (the new API code may change the included `nginx-gymrats-api.conf`), and check `/health` on both
   ports. `/health` does not touch the database, so before moving the IP also log in once on the machine with a team
   test account, the password typed at a prompt and never in the chat or shell history (`POST :8000/auth/login`) and
   read that account's `GET :8000/matches`; write access was checked in step 3. The battle server asks the API once
   at start-up (10 s limit, an error is ignored) to void the battles that were running at the backup (seen in 4); if
   the API was not up, restart `gymrats-battle` again once it is.
5. Move the static IP `52.78.38.225` to the new instance and add 443 to its Lightsail firewall: an instance made
   from a snapshot gets only 22 and 80 (firewall rules belong to each instance; seen on 11-29), and 80 is needed to
   issue the certificate. Then the IP certificate, which is issued
   for the IP, so only after it is attached:
   - **Snapshot:** the files in `/srv/gymrats/battle/tls` come along, but they are short-lived certificates (about
     6 days), so an older snapshot brings an expired one, and the renewal timer's first run (10 min after boot) came
     before the IP was attached; the next is 6 h later. Check the date with `openssl x509 -enddate -noout -in
     /srv/gymrats/battle/tls/config/live/52.78.38.225/fullchain.pem` and run `sudo systemctl start
     gymrats-cert-renew.service`.
   - **Fresh instance:** create the certbot virtualenv the script expects (`python3 -m venv
     /srv/gymrats/battle/certbot-venv`, then its `pip install certbot` at the version production runs; the
     `shortlived` profile needs a recent one)
     and run `server/deploy/install-https.sh`, which installs the HTTPS site, issues the certificate and enables the
     renewal timer. Its last line, a `curl https://52.78.38.225/battle-health` on the machine, fails there (below), so
     the script exits non-zero without printing `HTTPS_READY` even when everything before it worked. Treat it as done
     when the certificate is in `/srv/gymrats/battle/tls/config/live/52.78.38.225/`, `sudo nginx -t` passes and
     `gymrats-cert-renew.timer` is active, then run the check from outside.
   Either way, `curl https://52.78.38.225/battle-health` from outside the machine (it cannot reach its own public
   IP) must answer before step 6; until then HTTPS and WSS do not
   work for the installed app.
6. From outside: `/api/health`, a login, history, a battle and a stored result with the installed app; note the
   restored data time.

## Findings for the PM

1. **A hung process is not detected on production.** systemd restarts a service only when it exits. The P6 rule
   works (2 min 20 s in 3). Resolved 11-28: the health check runs on production every 30 s
   (`server-health-backup.md`).
2. **Backups are made only before a deploy.** The newest was 3 h old today only because of the P11 deploy; the one
   before it was from 11-27 12:04 UTC. On days without a deploy the data loss can exceed the 24 h RPO draft.
   Resolved 11-29: a backup every 12 h (`server-health-backup.md`).
3. **Backups are on the same disk as the database.** If the machine is lost, so are they. Resolved 11-29: the
   12-hourly copies go to a Lightsail bucket. There were no snapshots at all (checked 11-29 by a teammate);
   automatic snapshots are now on (daily, 22:00 KST, 7 kept).
4. **A restore needs `migrate`.** A backup older than the deployed code is missing migrations; the procedure now says
   so (5, step 3).
5. **A battle cut by a crash stays `active` until the battle server starts again**, then becomes `void`
   (`server_restarted`) with no history rows. That start-up call is made once and its failure is ignored, so the
   API must be up first (5, step 4); on a replacement booted from a snapshot, both services must be stopped before
   the restore (5, step 2). While the battle server is down, the players' apps show the connection lost.
6. **Static IP failover** was rehearsed on 11-29 (5) with a **new** IP: 4 min 27 s from creating the replacement to
   the first outside request from a test client. Moving `52.78.38.225` itself and the installed app reconnecting are
   still unverified and need a maintenance window. A replacement's firewall needs 443 added. On a replacement, the code must be
   brought up to the production release before `migrate` if the snapshot is older than the last deploy; a fresh
   instance needs users, nginx's HTTP site and the battle release set up first; and the IP certificate must be
   renewed (snapshot) or issued (fresh) after the IP is attached, with ports 80 and 443 open (5, steps 2–5).

## Automated checks

`server/tests/test_failover.py` (pytest, in-memory SQLite) covers what the restoration relies on: a backup of a live
database passes the integrity check; a restore brings back exactly the backup and drops what came after; after a
restore an existing account logs in and reads its history, a new account signs up and a result is saved; a battle
running at the backup comes back `active` and the battle server's recovery voids it, with no history rows.

```sh
cd server
.venv/bin/python -m pytest tests/test_failover.py -q
```
