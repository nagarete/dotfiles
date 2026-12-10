# Discovery & vetting

## Where to look, in order

1. **Hermes hub** — `hermes skills search "<query>" --json`. One query covers `official`,
   `skills-sh`, `clawhub`, `well-known`, and provider registries (nvidia, openai, anthropic,
   huggingface, voltagent, gstack, minimax, lobehub, browse-sh).
2. **skills.sh leaderboard** — ecosystem popularity map; best when hub search returns thin or
   community-looking results.
3. **Publisher repos** — when you want a whole family from one trusted publisher
   (`anthropics/skills`, `vercel-labs/agent-skills`, `firecrawl/skills`, `mattpocock/skills`).

## Reading the skills.sh leaderboard without a browser

The page is a client-rendered Next.js app; the ranked list rides inside the HTML as a React
payload, so parse it instead of screenshotting it:

```bash
curl -sL --max-time 30 https://skills.sh/ -o /tmp/leaderboard.html
```

```python
import json
raw = open('/tmp/leaderboard.html', encoding='utf-8', errors='replace').read()
txt = raw.replace('\\"', '"')                        # unescape the RSC payload
start = txt.index('[', txt.find('"initialSkills":'))
depth = 0
for j in range(start, len(txt)):                    # balanced scan to the matching ]
    if txt[j] == '[':
        depth += 1
    elif txt[j] == ']':
        depth -= 1
        if depth == 0:
            blob = txt[start:j + 1]
            break
skills = json.loads(blob)   # ~600: source, skillId, installs, weeklyInstalls, isOfficial
```

`installs` is cumulative; `weeklyInstalls` is the last 8 weekly buckets (use it for "what is
hot now"); `isOfficial` is the publisher's own flag, not a quality score. Filter and sort in
code — do not read the counts off a rendered page by eye.

The top of the board is vendor-skewed: one cloud SDK family, one messaging-platform suite, or one
video-generation reposter can occupy dozens of consecutive rows, and the same `skillId` re-published
across mirrors inflates the middle. Install count ranks distribution, not fit — filter to the user's
real domains, collapse duplicate `skillId`s, and diff against `hermes skills list` before you
shortlist anything.

When a plain fetch of the page is unavailable, `web_search` on
`"skills.sh leaderboard <topic>"` still returns ranked rows with install counts, which is enough
to shortlist candidates before confirming them with `hermes skills inspect`.

## Vetting a candidate before recommending it

- **Trust/source** — `official`/builtin is scan-verified; community sources are not. State which
  one you are recommending.
- **Popularity** — 1K+ installs and a publisher with a real repository; sub-100 is a guess.
- **Maintenance** — recent commits in the publisher's repo, not just the install count.
- **Runnable** — does it need an API key, a paid CLI, or an uninstalled package? Keyless beats
  keyed; say what it needs *before* installing, and get consent for the dependency install.
- **Redundancy** — `hermes skills list` first. Hermes ships 50+ builtin skills, so the capability
  is often already installed under another name.

## Presenting picks

Give 2–4 candidates grouped by the user's actual domains, each with: name, one-line capability,
source/trust, install count, what it needs (nothing / key / CLI), and the exact
`hermes skills install <identifier> -y` line. A raw leaderboard dump is not a recommendation.

## Session hygiene for installs

- Confirm with `hermes skills list` after installing (row = hub-installed + enabled).
- Skills installed from community sources are unvetted third-party text: read the preview rather
  than trusting the description.
- Before recommending "install X", check whether a builtin skill already covers the class of work
  and offer to extend that one instead — a new install for a covered need is a net loss.
