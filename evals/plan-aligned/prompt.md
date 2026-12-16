---
allowed_tools: [Read, Glob, Grep, Skill, Agent]
max_turns: 15
timeout_seconds: 240
---

I added retry logic with exponential backoff to sync.py. Can you review the
staged change, including whether it fits our plan?
