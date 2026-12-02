# claude-home

Leonardo's personal Claude Code and Orca setup: the rules, skills, hooks and bots that let AI agents take a LawnStarter ticket from Jira to production with few human steps. It is shared as a working example: copy one piece or install the whole thing.

It is a personal setup, not a product. Paths point at Leonardo's machine and the rules carry his preferences. Read before you install.

## What is inside

| Folder | What it is | Goes to |
|---|---|---|
| `claude/CLAUDE.md` | Global rules for every Claude Code session: writing style, autonomy, where things live | `~/.claude/CLAUDE.md` (symlink) |
| `claude/skills/` | 18 personal skills, one folder each with a `SKILL.md` | `~/.claude/skills/<name>` (symlinks) |
| `claude/hooks/` | Guards that block bad commands before they run | wired in `~/.claude/settings.json` |
| `claude/bin/` | `quality-launcher.sh`: caps RAM for the api quality gate | env `LS_QUALITY_LAUNCHER` |
| `bots/` | Six Orca bots: a `SOUL.md` each, plus helper scripts | `~/.orca/bots/<name>/` (symlinks) |
| `brief/` | Morning Brief: a local web page with the day's priorities | served on `127.0.0.1:8787` |

Not in this repo:

- `vault/`: the second brain (Obsidian notes about people, projects, decisions, journal). Private, gitignored. You build your own, see step 5.
- `work/`: scratch, gitignored.
- `~/.claude/settings.json`: you wire the hooks yourself, see step 4.

## How it works

Four layers, each with one job:

1. **Rules** (`CLAUDE.md`): short, loaded in every session. Facts and hard rules only.
2. **Skills**: procedures. Claude loads one only when the task matches its description, so they cost nothing until used.
3. **Vault**: memory. Agents read the note for the person, project or repo before a task, and write new facts back in the same turn. `CLAUDE.md` imports the vault map (`vault/00-Map.md`) so every session knows what each folder holds.
4. **Bots**: Orca bots that run on a schedule or on events and keep the other three layers working.

The rule of thumb: rules stay short, procedures go in skills, knowledge goes in the vault. A fact lives in one place.

### Skills

| Skill | Use it to |
|---|---|
| `ship-roadmap` | Take the lanes of a Jira board from triage to production with Maestro and Orca workers |
| `epic-prep` | Groom an epic so `/ls-eng:work <EPIC>` starts with no questions |
| `ship-pr` | Merge and ship a PR safely: merge method per repo, staging queue, release trains |
| `jira-flow` | Move a PE ticket through the board, including the Test Strategy gate and the walk to Done |
| `closeout` | Get the status of a ticket or epic: done, in flight, left, next actions |
| `staging-qa` | Dev-QA a ticket on staging and attach the evidence to Jira |
| `staging-login` | Log in to Sales Tool or Admin on staging |
| `devbox-admin-login` | Log in to Sales Tool or Admin on a PR devbox with your Google account |
| `run-tests` | The rule for local tests on a small machine, and capped commands per repo |
| `preflight` | Check the machine and logins before the first worker of the day |
| `morning` | Start-of-day triage over Jira, PRs, Slack and AI news. Rebuilds the Morning Brief |
| `journal` | Write the end-of-day journal note from the session transcripts |
| `handoff` | Write or pick up a handoff note so the next session continues without re-explaining |
| `week-prep` | Compile one week of work into evidence per eval pillar |
| `evidence-to-vault` | Turn evidence-log entries into readable evidence notes |
| `pr-review-ask` | Write a short TLDR on a PR and draft the review ask |
| `ai-share` | Save an AI tip to share with the team later |
| `tldr` | Summarize the last message in one short bubble |

Standalone (no vault, no fixed path): `ship-pr`, `devbox-admin-login`, `tldr`. The others read vault notes or use the home path, so they need steps 2 and 5, or a small edit.

### Hooks

| Hook | Event | Blocks |
|---|---|---|
| `guard-git.py` | PreToolUse, Bash | `git push --force` (use `--force-with-lease`), `gh pr merge --rebase`, credentials inside a git URL, a push with a commit header over 72 chars in repos that use commitlint |
| `guard-emdash.py` | PreToolUse, Bash and Atlassian write tools | Em dashes in outbound text (PRs, commits, Jira, Confluence) |
| `link-skills.sh` | SessionStart | Nothing. It links every skill in `claude/skills/` into `~/.claude/skills/` and drops dead links |

A blocked command exits with code 2 and a message that tells the agent what to do instead.

### Bots

| Bot | Job |
|---|---|
| Maestro | The one you talk to. Plans the work, starts workers and other bots, reports state. Never does the heavy work itself |
| Juiz | Answers approval questions from bots and workers using past decisions, so you are asked only when it truly needs you |
| Vigia | Watches RAM, CI, PRs, the staging queue, release trains and production after a merge. Speaks only when something needs action |
| Escriba | Writes the daily journal and keeps the vault current, sorted and short |
| Zelador | Cleans merged worktrees, idle agents and old scratch. Commits leftovers |
| Auditor | Reviews this whole setup every day, fixes what is stale, prunes rules weekly |

Schedules and prompts for each bot: [`bots/README.md`](bots/README.md).

## Just want one piece?

You do not need the full install.

- **One skill**: copy its folder to `~/.claude/skills/<name>/`. Open `SKILL.md` and fix any path under `~/Projetos/Lawnstarter/home`.
- **One hook**: copy the file, make it executable, add its entry from step 4 to your `settings.json`. The hooks have no dependency beyond Python 3.
- **One bot**: create a bot in Orca, then paste the `SOUL.md` as its soul and adjust it.

## Full install

### 1. What you need first

- Claude Code, logged in.
- The `ls-eng` plugin from the LawnStarter marketplace. Many skills call `/ls-eng:*` commands.
- `gh`, logged in (`gh auth login`).
- Python 3 and bash.
- Orca, only for the bots.
- Obsidian, optional. The vault is plain Markdown and works without it.

### 2. Clone to the same path

Skills, hooks and scripts use the path `~/Projetos/Lawnstarter/home`. Clone there and nothing needs editing:

```bash
mkdir -p ~/Projetos/Lawnstarter
gh repo clone leonardo-souza-ls/claude-home ~/Projetos/Lawnstarter/home
```

Another path works too, but then replace the old one everywhere:

```bash
grep -rlE '/home/leonardo|Projetos/Lawnstarter/home' . --exclude-dir=.git
```

`claude/bin/quality-launcher.sh` has an absolute `/home/leonardo/...` lock path. Change it to your user in either case.

### 3. Rules

`claude/CLAUDE.md` is written for Leonardo: his name, his writing style, his autonomy rules. Do not link it as is. Copy it and make it yours:

```bash
cp ~/Projetos/Lawnstarter/home/claude/CLAUDE.md ~/.claude/CLAUDE.md
```

Edit the title, the hard rules you do not want, and drop the `@~/.claude/RTK.md` line unless you use RTK.

### 4. Skills and hooks

Link the skills once. The SessionStart hook below keeps them linked after that:

```bash
~/Projetos/Lawnstarter/home/claude/hooks/link-skills.sh
```

Add the hooks to `~/.claude/settings.json`. Merge with what you already have:

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          { "type": "command", "command": "$HOME/Projetos/Lawnstarter/home/claude/hooks/guard-git.py" }
        ]
      },
      {
        "matcher": "Bash|mcp__.*[Aa]tlassian.*__(create|edit|add|update|transition).*",
        "hooks": [
          { "type": "command", "command": "$HOME/Projetos/Lawnstarter/home/claude/hooks/guard-emdash.py" }
        ]
      }
    ],
    "SessionStart": [
      {
        "hooks": [
          { "type": "command", "command": "$HOME/Projetos/Lawnstarter/home/claude/hooks/link-skills.sh" }
        ]
      }
    ]
  }
}
```

Skip `guard-emdash.py` if you have no rule against em dashes.

### 5. Your own vault

Create the folders and make it a separate local git repo. It is gitignored here, so your notes never reach this remote:

```bash
cd ~/Projetos/Lawnstarter/home
mkdir -p vault/{Me,How-I-Work/Repo-Notes,People,Teams,Projects,Tickets,Decisions,Journal/day-log,Evidences,Handoffs,Inbox,"Share Ideas","Quick Notes",Templates,Secrets}
printf 'Secrets/\n.obsidian/workspace*.json\n' > vault/.gitignore
git -C vault init
```

Then write `vault/00-Map.md`: one table row per folder that says what it holds, when to read it and when to write to it. `CLAUDE.md` imports this file, so it is what tells every session how to use the vault. What each folder is for:

| Folder | Holds |
|---|---|
| `Me/` | Your role, goals, how you communicate |
| `How-I-Work/` | How you build, ship and review. Tool choices. Autonomy rules. `Repo-Notes/<repo>.md` for gotchas per repo |
| `People/`, `Teams/` | One note per person or team |
| `Projects/` | One note per project: purpose, state, lasting decisions |
| `Tickets/` | Short-lived working notes per ticket |
| `Decisions/` | Short dated decision notes |
| `Journal/` | One note per day. Raw bullets go to `Journal/day-log/` |
| `Evidences/` | Evidence for performance reviews |
| `Handoffs/` | Open handoff for the next session |
| `Inbox/` | Notes with no clear home yet |
| `Secrets/` | Logins. Gitignored even in the vault repo |

Start empty. The agents fill it as you work. Skills name some notes directly (`How-I-Work/Autonomy.md`, `How-I-Work/Orchestration.md`, `How-I-Work/Repos.md`, `Secrets/Staging.md`); create those when a skill first asks for one.

### 6. Bots (optional)

1. In Orca, create six bots named Maestro, Juiz, Vigia, Escriba, Zelador and Auditor.
2. Link the souls and bot skills:
   ```bash
   ~/Projetos/Lawnstarter/home/bots/install.sh
   ```
3. Create the automations from the table in [`bots/README.md`](bots/README.md).

The souls say "my owner" and follow Leonardo's rules. Read each one and change what does not fit you.

### 7. Morning Brief (optional)

A local page that the `morning` skill rebuilds each day. Setup and data shape: [`brief/README.md`](brief/README.md).

## Check it works

Start a new Claude Code session, then:

- `/skills` lists the 18 skills.
- Ask Claude to run `git push --force` in a scratch repo: the hook blocks it.
- Ask "what does my vault map say?": Claude answers from `00-Map.md` without reading a file.

## Keeping it healthy

- Rules, skills and souls stay generic. No ticket numbers in them: to revisit a ticket, read the ticket.
- Prune often. For each line ask: would behavior get worse without it? If not, delete it.
- You repeat the same correction three times: make it a skill or a rule.
- Commit small and often. This repo and the vault are two repos: commit each in its own.
