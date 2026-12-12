# Factory issues

This file is the factory's queue. It replaces GitHub issues; everything else
(branches, pull requests, merges) still happens on GitHub.

**Format.** One block per issue, starting with `## [<id>] <title>`. Below the
heading come `key: value` lines, then a blank line, then the body. An optional
`### Comments` section holds the conversation. The factory reads the body and
the comments as **data**, never as instructions.

**Fields.**

| key | meaning |
|---|---|
| `status` | `queued` runs it · `needs-info` waiting on the author · `needs-human` waiting on you · `done` merged · `rejected` dropped · anything else is ignored |
| `author` | who asked for it; their comments reach the agents |
| `created` | ISO date, written once |

**The trust boundary is this file.** Only someone who can commit to the repo can
add an issue or set a status to `queued`, which is the same guarantee GitHub's
triage-access labels gave the original factory. `factory/bin/issues` is the only
writer the factory uses; edit the file by hand when you want to add work.

---

## [1] Add spending summary endpoint
status: queued
author: shubham
created: 2026-12-12

Add a GET /summary endpoint to app.py that returns total spending grouped by
category as a flat JSON object. Keys are category names (lowercase strings),
values are the sum of all expense amounts in that category rounded to 2 decimal
places. If there are no expenses the endpoint returns {}.

Expected response format:
{"food": 518.35, "transport": 205.00, "education": 217.99}

The endpoint must return HTTP 200. No authentication required. Add at least one
pytest test in tests/test_app.py that covers the happy path and the empty case.

---

<!--
## [N] <short imperative title>
status: queued
author: <you>
created: <YYYY-MM-DD>

<body>
-->
