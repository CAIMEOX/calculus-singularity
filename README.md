## Run Locally

1. Install dependencies:
   `pnpm install`
2. Start the Vite dev server:
   `pnpm dev`
3. Open the app in the browser:
   `http://localhost:3000/` or the next free port Vite prints

Project layout:

- `model/`: pure game model, level data, replay/projector logic
- `web/`: Rabbita UI, browser IO, persisted saved levels
- `cmd/main/`: JS entry point mounted by Vite

The frontend now runs directly from the MoonBit + Rabbita build at project root.
