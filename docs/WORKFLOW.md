# Git workflow

| Branch | Purpose | Changes through |
|---|---|---|
| `main` | Finished milestones | Promotion pull request from `pre-prod` |
| `pre-prod` | Reviewed submilestones | Pull request from a submilestone branch |
| `m<milestone>.<sub>-<name>` | One submilestone, such as `m2.1-entities` | Commits |

The only direct commit to `main` is the initial baseline.

## Submilestone
1. Branch from the latest `pre-prod`.
2. Commit in TDD steps: `test:` for the failing test, then `feat:` or `fix:` to make it pass, then `refactor:` if needed.
3. Run format, analysis and tests.
4. Open a pull request into `pre-prod` with the requirement IDs, what changed, test results and anything the reviewer should check.
5. The owner reviews and merges it. Work on the next submilestone may start on top of it while the review is pending; pull requests are still merged in order.

## Milestone
When all its submilestones are merged, open a promotion pull request from `pre-prod` to `main`. The owner reviews and merges it.

## Rules
- Use merge commits, not squash, so the test-first history stays visible and the two long-lived branches do not diverge.
- Do not rewrite published history.
- Commits use the owner's git identity, with no AI attribution.
- AI never merges a pull request.
