# CLAUDE.md

راهنمای Claude Code برای این مخزن (اپِ فلاترِ «پرشین بال»). جزئیاتِ پروژه در
[README.md](README.md) و تنظیماتِ Firebase در [FIREBASE.md](FIREBASE.md) است.

## gstack

[gstack](https://github.com/garrytan/gstack) is installed at
`~/.claude/skills/gstack` and provides these slash-command skills; prefer them
for the matching task instead of improvising the workflow:

- Product & planning: `/office-hours`, `/plan-ceo-review`, `/plan-eng-review`,
  `/plan-design-review`, `/plan-devex-review`, `/autoplan`, `/eval-plan`
- Design: `/design-consultation`, `/design-shotgun`, `/design-html`,
  `/design-review`
- Code quality: `/review`, `/deslop-shared-libs`, `/test-audit`,
  `/devex-review`, `/investigate`, `/retro`
- Security: `/cso`
- QA & browsing: `/qa`, `/qa-only`, `/browse`, `/connect-chrome`, `/scrape`,
  `/setup-browser-cookies`
- Shipping & ops: `/ship`, `/land-and-deploy`, `/canary`, `/benchmark`,
  `/setup-deploy`, `/setup-gbrain`, `/document-release`, `/document-generate`,
  `/codex`
- Safety modes: `/careful`, `/freeze`, `/guard`, `/unfreeze`
- Maintenance: `/gstack-upgrade`, `/learn`

For web browsing during gstack workflows (QA, scraping, design review), use
gstack's `/browse` skill. The Claude desktop app's own browser tools remain
available for ad-hoc checks outside those workflows.
