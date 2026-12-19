---
name: investigate
description:
  Use when asked to investigate a bug, error, log, alert, failing job, ticket, or report.
argument-hint: "<link | pasted text | description>"
---

Investigate $ARGUMENTS and report what's going on. Don't change code until asked.

- Check whether it's new: still happening? One-off, flaky, or recurring? Already reported
  elsewhere, caused by a recent change, or already fixed?
- Find the original trigger, not just where the error surfaced.
- Back each claim with a source (link, log line, `file:line`). Name the hypotheses you
  ruled out and why. If you can't pin down the cause, say what's missing.

Lead with a short verdict and your confidence, then the explanation. Keep it brief. End
with fix options, a recommendation, and how we'd verify the fix.
