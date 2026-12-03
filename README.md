---
title: GH Copilot Custom Agent Demo
description: Demo workspace for testing custom agents without pushing local agent configuration.
---

# GH Copilot Custom Agent Demo

## Custom Agent Demo

Add local custom agents under `.github/agents/` and test them in VS Code. The `.gitignore` excludes that folder, so new agent files are not included in normal commits. Commit the `.gitignore` rule to share this protection with other contributors.

Git does not ignore files that are already tracked, and `git add -f` can override the rule.

## Install Agents From a Repository

Set `CUSTOM_AGENTS_URL` to an HTTPS Git repository containing agent files under `.github/agents/`, then run:

```bash
CUSTOM_AGENTS_URL=https://github.com/your-org/your-agents.git \
	./scripts/install-custom-agents.sh
```

The script preserves existing agents and stops if a source file conflicts with a local file. Add `--force` to replace conflicting files.