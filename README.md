# Tabla Liga Palermo

Tablas, resultados por categoría y cruces pendientes de las series A y B de la Liga Palermo 2026, con resultados en vivo reportados por la gente.

This branch rebuilds the site as a Phoenix + Ash + Oban app. The current static Astro site lives in `legacy/` as the reference for the data parser and pages, until the Phoenix app reaches parity.

## Development

The checkout runs under [Encargado](https://github.com/ingenious-agency/encargado), which owns its Postgres container, ports and the private tailnet URL.

```sh
MISE_NO_ENV=1 encargado register   # first time in a fresh checkout or worktree
encargado expose web               # first time: claims the tailnet URL
encargado dev web                  # starts Postgres, runs setup and migrations, starts Phoenix
encargado urls
encargado logs web -f
encargado stop
```

Run tests with `mise exec -- mix test`, and `mise exec -- mix precommit` before committing. Mise reads this checkout's Postgres port from Encargado.
