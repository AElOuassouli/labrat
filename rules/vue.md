---
paths:
  - "**/*.vue"
  - "**/*.ts"
  - "**/package.json"
---

# Vue 3 + TypeScript

- **Dependencies**: `npm install <package>` (`-D` for dev), never edit the dependency lists of `package.json` by
  hand.
- **Style**: ESLint and Prettier as the project configures them, and `vue-tsc` for types, through the component's
  commands.
- **Components**: `<script setup lang="ts">` and the Composition API. Stores (Pinia) hold server data, composables
  (`use*.ts`) hold reusable logic. Use the project's import alias for `src/`, and don't import what the project
  auto-imports.
- **HTTP** only through the services layer, never directly in a view or a component.
- **State in the URL**: entity ids in the path, page state in the query.
- **Generated files** (`*.d.ts` written by codegen or plugins) are regenerated, never edited.
- **Tests**: Vitest + `@vue/test-utils` next to the code (`*.spec.ts`), Playwright for end-to-end tests. Each test
  installs its own store and unmounts what it mounts.
