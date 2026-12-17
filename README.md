# Tutto

A phone-friendly helper for the dice game Tutto. You roll real dice; the app draws the cards and counts the points. It is plain HTML, CSS and JavaScript with no build tools and no framework. Open a file in a browser to run it.

Live site: https://jupiicham.github.io/tutto/ (GitHub Pages serves the `docs/` folder).

## Files

- `index.html`: **the file to edit.** It's the whole app, with pastel cards drawn as inline SVG in `CARD_SVGS`.
- `cards/*.jpg`: the 13 card images, 400×560 (5:7). They are bonus_200 to bonus_600, stop, fireworks, straight, double, plus_minus, clover, card_back and winner. Replace a picture by saving a new file under the same name.
- `docs/index.html`: **generated, don't edit.** It's the site version: `index.html` plus the card images built in as base64. `tools/autopush.ps1` makes it automatically by adding `Object.assign(CARD_SVGS,{...})` just before `const SVG_KEY=` and a `.card>img` CSS rule.
- `tools/autopush.ps1`: the watcher. Whenever `index.html` or a card changes, it rebuilds `docs/index.html`. A few seconds after any file stops changing, it commits and pushes to GitHub. A Windows task called "Tutto auto-push" starts it at login. Its log is `tools/autopush.log`.
- `tools/install-autopush.ps1` / `tools/uninstall-autopush.ps1`: add or remove that login task. To pause it until the next login, run `Stop-ScheduledTask 'Tutto auto-push'`. To start it again, run `Start-ScheduledTask 'Tutto auto-push'`.

## How the app works

- **State.** Everything lives in `S`, saved to `localStorage` under the key `dice-night-deck-v1`. Undo keeps a stack of JSON snapshots in `hist`. Keep old saves loading: any new field needs a default in `start()`.
- **Rendering.** `render()` redraws the screen from `S`. Each action is a function (`draw()`, `cdraw()`, `end()`, `tutto()`, `newGame()`) followed by `render()`.
- **Modes.** `S.mode` is `'score'` or `'cards'` (draw only). Both use the table from `ctableHTML()`, where you tap the deck to draw.
- **Languages.** The texts are in `L={en,de,vi}` and shown with `tr(key, ...args)`. Every new text needs an entry in all three. Default player names are translated with `nm()`.
- **Deck.** 56 cards: 25 Bonus (5 each of 200 to 600), 10 Stop, 5 each of Fireworks, Straight, x2 and Plus/Minus, and 1 Clover. When the deck is empty it reshuffles: `refill()` sets `shuf`, and `render()` plays the full-screen diagonal card spring `spring()` (the `.spring` CSS). The "Test shuffle" button plays `spring()` only.
- **Motion.** All animations sit inside `@media (prefers-reduced-motion:no-preference)`.
- **Screen size.** It's mostly used on a phone about 375px wide. Keep tap targets at least 44px and avoid sideways scrolling.

## House rules

- A Tutto ends the turn.
- Fireworks allows at most one Tutto.
- At least 2 players.
- The default target score is 6000.
- Clover wins at once after two Tuttos in a row.
