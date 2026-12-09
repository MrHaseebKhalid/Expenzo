# Project Notes

## Git workflow

- Make one commit per logical change. When a change is substantial enough
  to stand on its own (a bug fix, feature, refactor, or meaningful wiring
  of previously dead code), commit it separately with a conventional
  commit message (`feat:`, `fix:`, `refactor:`, etc.) instead of batching
  unrelated edits into one commit.
- Do not commit unrelated local-only changes (e.g. IDE-generated Gradle
  wrapper bumps) without checking with the user first.

## Verification

- Run `dart analyze lib` before committing.
