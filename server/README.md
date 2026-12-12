# GymRats API

Django + Django REST Framework backend for accounts and match history. The app
reaches it at `https://52.78.38.225/api` (nginx forwards `/api/` to gunicorn on
`127.0.0.1:8000`).

## Endpoints

| Method | Path | Body | Result |
|---|---|---|---|
| GET | `/health` | | `{"status": "ok"}` |
| POST | `/auth/signup` | `nickname`, `login_id`, `password` | 201 `{token, user}`; 409 `login_id_taken` |
| POST | `/auth/login` | `login_id`, `password` | 200 `{token, user}`; 401 `invalid_credentials` |
| GET | `/users/me` | | `{id, login_id, nickname, best_reps, last_match}` |
| POST | `/matches` | `client_id`, `exercise`, `opponent_name`, `my_reps`, `opponent_reps`, `played_at`, optional `feedback` (`{summary, report}`) | 201 the saved match; 200 when that `client_id` was saved before |
| GET | `/matches?limit=20&before=<id>` | | `{items, next_before}`, newest first; each item has `outcome`, `reason`, `has_feedback`, `feedback_summary` |
| PUT | `/matches/feedback/<client_id>` | `summary`, `report` | 201/200 `{client_id, summary}`; stores the user's form report (online battles use the `result_id`) |
| GET | `/matches/<id>/feedback` | | `{match_id, summary, report}`; 404 `not_found` when none or not the user's |

Every endpoint except `/health`, sign-up, and login needs `Authorization: Bearer <token>`
(a JWT); without a valid one the answer is 401 `invalid_token`. A user only sees their
own matches. Invalid fields get 422 with the reasons in `detail`.

The battle server (P11, `docs/iteration-2-protocol.md` §8) stores online results through
`POST /internal/results`, `/internal/battles/start`, `/internal/battles/void`, and
`/internal/battles/recover`. They need the `X-Results-Secret` header (`RESULTS_SECRET` in
`/srv/gymrats/.env`), answer only direct loopback calls, and nginx does not forward
`/api/internal/`. Each result becomes one match row per player with `client_id = result_id`.

Rules: `login_id` is 4 to 20 lowercase letters, digits, or `_`; `nickname` is 1 to 12
characters; `password` is 8 to 64 characters. Passwords are stored as bcrypt hashes.

## Layout

```
gymrats/     settings, URLs, error format (exceptions.py), WSGI
accounts/    User model, sign-up, login, /users/me
matches/     Match model, save and list
tests/       pytest-django
deploy/      systemd unit and nginx snippet for the team server
```

## Run locally

```
cd server
python3.12 -m venv .venv
.venv/bin/pip install -r requirements-dev.txt
.venv/bin/python -m pytest
export DJANGO_SECRET_KEY=$(python3 -c "import secrets; print(secrets.token_urlsafe(48))")
export JWT_SECRET=$(python3 -c "import secrets; print(secrets.token_urlsafe(48))")
.venv/bin/python manage.py migrate
.venv/bin/python manage.py runserver 0.0.0.0:8000
```

Without `DATABASE_URL` it uses `./gymrats.db`. The server refuses to start when a
secret is shorter than 32 characters. An emulator reaches this server at
`http://10.0.2.2:8000` (`flutter run --dart-define=GYMRATS_API=http://10.0.2.2:8000`).

## Deploy to the team server

Settings come from `/srv/gymrats/.env` (keys as in `.env.example`); never commit real values.

```
# on the server, as a member of the gymrats group
cd /srv/gymrats/backend            # a copy of this server/ folder
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
set -a; . /srv/gymrats/.env; set +a
.venv/bin/python manage.py migrate
sudo cp deploy/gymrats-api.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl restart gymrats-api
curl -s http://127.0.0.1:8000/health
```

nginx includes `deploy/nginx-gymrats-api.conf` in the HTTPS site on port 443
(`deploy/nginx-gymrats-https.conf`, installed as
`/etc/nginx/sites-available/gymrats-https`). The port 80 site serves only the ACME
challenge for certificate renewal. Check from outside with
`curl -s https://52.78.38.225/api/health`.
