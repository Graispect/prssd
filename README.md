# prssd (by graispect)

[![tests](https://github.com/Graispect/prssd/actions/workflows/tests.yml/badge.svg)](https://github.com/Graispect/prssd/actions/workflows/tests.yml)
&nbsp;·&nbsp; [app store](https://apps.apple.com/us/app/prssd/id6802558645) &nbsp;·&nbsp; [portfolio](https://graispect.com/portfolio/)

a pressed digital bouquet you send as a link.

each flower carries a meaning. arrange a bouquet, write a short card, and send it.
they open it, press it into their own garden, and can write you a letter back.

<p>
  <img src="docs/screenshots/01-home.png" width="180" alt="home">
  <img src="docs/screenshots/02-flowers.png" width="180" alt="choosing flowers">
  <img src="docs/screenshots/03-card.png" width="180" alt="writing the card">
  <img src="docs/screenshots/04-receive.png" width="180" alt="opening a bouquet">
</p>

### try it

- **in your browser, no iphone needed:** [open a bouquet i sent you](https://graispect.com/prssd/?d=eyJiIjpbInNmIiwiZGEiLCJmbSIsImh5IiwiZXUiXSwidCI6InlvdSIsImQiOiJhIGxpdHRsZSBib3VxdWV0IGZyb20gbXkgcG9ydGZvbGlvLiB0YXAgYXJvdW5kLiIsImYiOiJtayJ9). this is the real link format the app sends.
- **on iphone:** [get it on the app store](https://apps.apple.com/us/app/prssd/id6802558645).
- **run the code:** see [run it](#run-it) below.
- **see the tests:** every push runs them automatically. [watch the runs here](https://github.com/Graispect/prssd/actions).

---

### what's in here

| target | what it does |
|---|---|
| `prssd` | the app: build a bouquet, write the card, send it, and keep the ones you get in your garden |
| `prssdMessages` | imessage extension: build and send a bouquet without leaving the conversation |
| `prssdWidget` | home-screen widget: the last bouquet someone pressed into your garden |
| `web/` | the web page links open on, so a bouquet works even without the app |
| `prssdTests` | unit tests for the link codec and bouquet layout |

### how a bouquet fits in a link

there's no server. the whole bouquet (flowers, wrap, ribbon, card, colours) is encoded into the link itself. see [`PosyCodec`](prssd/Posy.swift).

- **compact.** flower ids become 2-letter codes, default styles are left out, and the payload is base64url. links came out about 40% shorter than the first version.
- **backwards compatible.** older links still open: full-json payloads and the old `#fragment` links both decode.
- **a real trade-off.** the payload first lived in the `#fragment`, so it never left the phone. but messages drops everything after `#` when a link is tapped, which sent people to an empty screen. the payload moved to the `?d=` query so taps work, at the cost of the web host being able to see it. that decision is written down in the code.
- **shared with the web.** the same codes are used by `web/index.html`, so links round-trip between app and browser.

### design notes

- every flower is drawn in code with swiftui shapes (no image assets). see [`PressedFlower.swift`](prssd/PressedFlower.swift).
- bouquets of 1–9 use a hand-placed fan; bigger ones pack into a golden-angle (phyllotaxis) dome so up to 31 blooms arrange evenly. see [`Bouquet.swift`](prssd/Bouquet.swift).
- a deterministic "wobble" makes each bloom slightly imperfect, but the same every time a bouquet is opened.
- the planning doc is in [`docs/blueprint.md`](docs/blueprint.md), and the release notes are in [`docs/release-notes`](docs/release-notes).

### tests

the link is the product: if the codec breaks, a bouquet someone already sent can never be opened again. so the tests cover:

- every field surviving encode → decode, including arabic, emoji and line breaks
- default styles being left out but still resolving the same
- old `#fragment` and full-json links still opening
- broken links failing safely instead of crashing
- every bloom slot staying inside the frame for every bouquet size

run them in xcode with **⌘U**, or let [github actions](.github/workflows/tests.yml) run them on every push.

### run it

1. open `prssd.xcodeproj` in xcode 26 or newer.
2. pick an iphone simulator and press **⌘R**.

requires ios 18.6+. the widget and imessage extension share data through an app group, so signing with your own team means changing the group id.

### stack

swift · swiftui · widgetkit · messages · app groups · zero backend

### privacy

no accounts, no database, no analytics. the app store privacy label is "data not collected".

---

designed, built and shipped by [mk](https://graispect.com/portfolio/) under graispect llc.

peace, mk
