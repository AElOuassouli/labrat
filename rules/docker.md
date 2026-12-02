---
paths:
  - "**/Dockerfile"
  - "**/*.Dockerfile"
  - "**/compose*.yml"
  - "**/compose*.yaml"
---

# Docker and compose

- **Secrets** never go in a Dockerfile or a compose file; build arguments carry only public values. Runtime secrets
  come from gitignored `.env` files documented in a tracked `.env.example`.
- **Ports** are published on `127.0.0.1` in development, never on all interfaces.
- **Build contexts** stay within the component's folder; shared code comes in through named build contexts
  (`additional_contexts`), never by widening a context.
- **Images** pin their base tags; updates go through the dependency bot, not by hand.
- When ports, services or environment variables change, update the component README and its `.env.example`.
