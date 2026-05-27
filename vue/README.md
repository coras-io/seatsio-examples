# Coras + seats.io, Vue example

Vue 3 single page that renders a seat map for one Coras performance. See `../README.md` for the
data flow and config.

## Run

```bash
cd examples/vue
cp .env.example .env     # then fill in VITE_CORAS_API_BASE and VITE_CORAS_DISTRIBUTOR_ID
npm install
npm run dev
```

Open the printed URL. Selecting a seat logs to the console.

## Files

- `src/coras.js` - config, API calls, and the transform. This is the reusable part.
- `src/App.vue` - fetch on load, then render the chart.

To show another date, change `date` + `instanceId` in `src/coras.js`. If the chart does not load,
check that `region` matches your seats.io workspace.
