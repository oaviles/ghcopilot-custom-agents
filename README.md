---
title: GH Copilot Custom Agent Demo
description: Demo workspace for testing custom agents without pushing local agent configuration.
---

# GH Copilot Custom Agent Demo

## Custom Agent Demo

Add local custom agents under `.github/agents/` and test them in VS Code. The `.gitignore` excludes that folder, so new agent files are not included in normal commits. Commit the `.gitignore` rule to share this protection with other contributors.

Git does not ignore files that are already tracked, and `git add -f` can override the rule.