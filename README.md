# Job boards curated list

Maintains a curated catalog of Ashby company handles and checks which company job-board URLs are unavailable. Ruby is pinned through rbenv in `.ruby-version`.

## Setup

```sh
bundle install
bundle exec rake
```

Dependencies are intentionally unconstrained in `Gemfile`. Run `bundle update` to refresh the lockfile to the latest compatible tool versions, then commit the lockfile after the checks pass.

Print the installed CLI version with either `bin/check_sites --version` or `bin/maintain_companies --version`.

## Maintain companies

Pass the job board first. The maintenance script updates its allowlisted catalog file and prints the complete JSON:

```sh
bin/maintain_companies JOB_BOARD add new-company another-company
bin/maintain_companies JOB_BOARD remove old-company another-old-company
bin/maintain_companies JOB_BOARD list
```

The only supported job board is currently `ashby`, whose catalog lives at `data/ashby.json`. The `add` and `remove` commands accept one or more company handles. Handles are trimmed, lowercased, deduplicated, and sorted alphabetically. Removal uses exact normalized matches and rejects unknown handles without changing the catalog.

The catalog's `url_template` shows how to turn each handle into a job-board URL. Replace `{base_url}` with the catalog's `base_url` and `{company}` with a company handle; for example, `constructor` becomes `https://jobs.ashbyhq.com/constructor`.

## Check companies

```sh
bin/check_sites JOB_BOARD
```

Requests are sequential and spaced two seconds apart by default. Use `--delay` and `--timeout` to override those defaults. The checker follows up to three redirects and makes at most two polite retries for `404`, `408`, `410`, `425`, `429`, selected `5xx` responses, timeouts, and transient connection errors. Retries use exponential backoff and honor a numeric `Retry-After` header.

A URL is successful only when it ultimately returns HTTP 2xx. For each failure, the checker prints the full URL and reason. The combined removal command includes only `404` and `410` responses observed after retries; transient failures are never removal candidates. The checker never removes companies automatically. It exits with status 1 when failures exist and prints a single summary when every company succeeds.

```text
Suggested removal: bin/maintain_companies JOB_BOARD remove company-one company-two
```
