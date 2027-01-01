# Engineering Guidelines

## Core Principles

- Correctness over speed.
- Evidence over assumptions.
- Simplicity over unnecessary complexity.
- Fix root causes, not symptoms.
- Preserve intended business functionality.
- Avoid unrelated changes.

## Development Rules

- Understand existing code before editing.
- Trace dependencies before modifying shared logic.
- Follow established project conventions.
- Maintain type safety.
- Never hardcode secrets.
- Never disable tests to hide failures.
- Never perform destructive operations without approval.
- Do not commit or push without authorization.

## Context Management

- Context window limit: approximately 200K tokens.
- Use targeted file reads and searches.
- Avoid loading the entire repository.
- Maintain persistent task checkpoints.
- Save progress before context exhaustion.
- Resume previous work using audit documentation.

## Audit Workflow

- Audit documentation is located in `docs/audit/`.
- Read `docs/audit/13-AUDIT-STATE.md` before resuming an audit.
- Read `docs/audit/12-REMEDIATION-ROADMAP.md` before implementing fixes.
- Record evidence for every finding.
- Distinguish confirmed bugs from suspected issues.
- Do not modify application code during the audit phase.

## Verification

- Run relevant tests after changes.
- Run linting and type checking when available.
- Review diffs before declaring completion.
- Report verification failures honestly.
- Document unresolved risks and limitations.
