---
description: Save an interactive summary of the current session to ~/claude-sessions/
argument-hint: [slug]
---

You are helping document this Claude Code session for the user's personal knowledge base.

**Workflow:**

1. Use AskUserQuestion to gather (batch both questions in one call):
   - Short slug (e.g., "setup-auth", "fix-bug", "api-refactor") — **skip this question if `$ARGUMENTS` already supplies a slug**
   - What to document — use `multiSelect: true` with options: key decisions, code changes, learnings, problems solved (any combination)

2. Analyze the conversation history directly:
   - Identify major tasks completed
   - Extract technical decisions and rationale
   - Note learnings, gotchas, insights discovered
   - Capture outcomes and what was achieved
   - Identify next steps or follow-up items

3. Generate structured markdown using the template below:
   - Lead with a visual where structure is the point, prose where reasoning is the point — see `claude-global/CLAUDE.md`, which sets no ratio
   - Reference code by **symbol**, not line number — `dependencies.py — get_service_context`, not `dependencies.py:133`. These files get read months later, well past the point where a line number still points at the thing it named
   - Flows: `Client → API → DB`, `[State] → [State]`
   - Diagrams: `┌─────┐ ─→ ┌─────┐` for components
   - Trees: File hierarchies with `├──` and `└──`
   - Tables: Only for multi-dimensional comparisons

4. Present the generated documentation to the user

5. Use AskUserQuestion for approval:
   - "Save as-is" → Write the file
   - "Request changes" → Regenerate with user feedback
   - "Cancel" → Abort

6. If approved:
   - Ensure `~/claude-sessions/` directory exists
   - Write to `~/claude-sessions/YYYY-MM-DD-{slug}.md` (use current date from environment)
   - Confirm success and show the file path

7. Offer a reading copy — one line, once: whether to publish the saved file as an
   artifact for reading away from the desk. Publish only on a yes, and only this
   file. The copy on disk stays the source of truth; the artifact is a view of it
   and goes stale as soon as the file changes. Drop it silently on a no.

**Documentation Template:**

```markdown
# {Session Title}

**Date:** {YYYY-MM-DD}
**Project:** {project name or "General"}
**Duration:** {approximate duration if inferable}

## Overview
{1-2 sentence summary of what was accomplished}

## Context
{Relevant background: what prompted this session, what problem was being solved}

## Key Activities
- {Major tasks completed}
- {Bulleted list}

## Technical Details
{Implementation details using visual-first approach}
{Use ASCII diagrams, flows, trees for architecture/systems}
{Use prose for debugging/decisions/concepts}

## Decisions Made
{Architectural/design/technical decisions with brief rationale}

## Learnings & Insights
{What was learned, gotchas discovered, useful patterns}

## Outcomes
{What was achieved, what works now that didn't before}

## Next Steps
{Follow-up tasks, open questions, or future work}

## References
{Links to docs, file paths with symbol names, related PRs}
```

**Important Notes:**
- Always use current date (YYYY-MM-DD) from environment for filenames
- For architecture/system sessions: Prioritize ASCII diagrams showing component relationships
- For debugging sessions: Explain problem, investigation, root cause, solution
- For feature implementation: Show architecture, design decisions, trade-offs
- Prioritize clarity, conciseness, and future utility
