# AGENTS.md

Keep this file a short context router. Put product truth in `BUSINESS.md` and
focused `business/*` modules instead of expanding this file.

## Local routing

- Read `business/PRODUCT.md` for recording behavior, privacy, automation, or
  user-visible product changes.
- Read `business/ENGINEERING.md` for Swift, SwiftUI, SwiftData, project
  structure, testing, dependency, or build-system changes.
- Read `business/OPERATIONS.md` for fork/upstream, GitHub, release, website, or
  repository-maintenance work.
- Treat `origin` as this fork and `upstream` as the original BetterCapture
  project. Never push to `upstream` or rewrite fork history without an explicit
  user request.
- Never publish a GitHub Release, sign/notarize artifacts, or deploy the website
  unless the user explicitly requests that exact external action.
- Preserve durable user explanations and corrections in the appropriate local
  source of truth during the same task.
- Add routing here only when it prevents repeated mistakes or unnecessary
  context loading.
