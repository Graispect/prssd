# prssd — build blueprint

*A graiii app. Send a pressed digital bouquet that actually means something — and get a letter back.*

Status: pre-build blueprint (v0.1) · Owner: mk · Platform: iOS (SwiftUI) · Backend cost target: **$0, zero maintenance**

---

## 1. One-liner

**prssd** lets you send a hand-drawn bouquet built only from a curated set of *your* favorite flowers — each carrying a real Victorian flower-language meaning — to someone you love. They open it, keep it pressed in their garden, and **write you a letter back**. It can even land on their home-screen widget. No accounts, no server bill, nothing to babysit.

## 2. Why this beats digibouquet (the 10x)

| | digibouquet | **prssd** |
|---|---|---|
| Direction | One-way send | **Two-way: send → letter back** |
| Flowers | Generic watercolor set | **Your curated favorites, cool-palette + one gold pop** |
| Meaning | Decoration only | **Floriography — the bouquet is a coded message before you write** |
| Keepsake | Link expires into the void | **Pressed into an on-device garden that grows** |
| Home screen | — | **Widget: a pressed flower from your people** |
| Infra | Vercel server + donation begging | **$0 forever — links + iCloud** |
| Platform | Website | **Native iOS app + iMessage extension + widget** |

The core reframe: **a posy was historically a coded love-letter.** prssd makes the bouquet *say something* on its own, which makes the reply feel inevitable instead of bolted on.

## 3. The flower set (curated — approve / edit these)

Cool palette (blue / purple / grey / white) with **sunflower** as the lone warm accent. Meanings drawn from real floriography, tuned positive.

### Your named favorites
| Flower | Palette | Proposed meaning |
|---|---|---|
| **Sunflower** | gold (the one pop) | adoration, loyalty, "you're my sun" |
| **Baby's breath** | white | everlasting & pure love; the thread that holds it together |
| **Daisy** | white/yellow | innocence, loyal love, "I'll keep your secret" |
| **Lily** | white | devotion, renewed soul, majesty |
| **Lavender** | purple | devotion & calm, "I'm thinking of you" |
| **Cherry blossom** | pink/white | fleeting beauty, "this moment matters" |
| **Sky-blue aster** | blue | patience, remembrance, love that endures |

### Suggested additions to fill out the palette (pick any)
| Flower | Palette | Meaning — why it fits prssd |
|---|---|---|
| **Forget-me-not** | blue | true love, memory — literally "don't forget me" (perfect for a keepsake/reply app) |
| **Hydrangea** | blue/purple | gratitude, heartfelt emotion |
| **Iris** | purple/blue | hope, faith, cherished friendship |
| **Wisteria** | purple | tenderness, devotion, gentle letting-go |
| **Bluebell** | blue | constancy, humility, gratitude |
| **Statice (sea lavender)** | purple/white | remembrance — a real *dried* flower, on-theme with "pressed" |
| **White rose** | white | reverence, new beginnings |
| **Delphinium** | blue | big-hearted openness, lightness |

### Greenery / filler (the grey)
- **Dusty miller** (silver foliage) — support, "I'm here"
- **Eucalyptus** (grey-green) — protection, wellbeing
- **Thistle** (purple-grey) — resilience, protection

> Action for mk: cross out any you don't like, add any I missed, and tweak meanings. v1 art needs each of these hand-drawn (see §4).

## 4. Art direction

- **Mood:** pressed / preserved. Think real flowers flattened under glass, slightly translucent, soft paper grain. Cool desaturated blues–purples–greys–whites, **sunflower is the only saturated warm element** anywhere in the app.
- **Line:** hand-drawn ink outline + washed fill, like digibouquet's texture but cooler and more "specimen / botanical plate" than cute.
- **Each flower** ships as: (a) a standalone sticker asset, (b) an "arranged" variant. Vector (PDF/SVG) preferred for crisp scaling into widgets.
- **Type:** monospace for UI labels (graiii signature), a soft serif for the written card.
- **Background:** off-white paper in light mode; deep ink-blue "night pressing" in dark mode.

## 5. User flows

**Send:** open app → *build a posy* (pick 4–9 blooms from your set) → auto-arrange + wrap → write the card (`Dear ▮ … ▮ Sincerely ▮`) → optionally see the "meaning" of the posy it composed → **Send** (share link + iMessage) .

**Receive (has app):** taps link/bubble → posy unfolds/animates → reads card + sees what the flowers *mean* → posy is **pressed into their garden** → prompt: *"write ▮ back?"*

**Receive (no app):** link opens the free static viewer on graispect.com — sees the posy + card, gentle "get prssd to press it & reply" nudge.

**Reply:** recipient writes a letter (and can send a posy back) → encoded into a return link/bubble → sender opens it → saved into the exchange thread in their garden.

**Garden:** on-device collection of every posy sent & received, grouped by person, pressable/scrollable like a flower press book. This is the retention loop.

**Widget:** shows the most recent posy received. (A) updates when they open a link; (B) with iCloud, appears automatically.

## 6. Screens (v1)

1. **Home / garden** — your press-book of exchanges + a big "make a posy" button.
2. **Bloom picker** — the curated grid; tap to add, running count, each shows its meaning on long-press.
3. **Arrange** — auto-composed bouquet, swap greenery/wrap, reorder.
4. **Card** — Dear / body / Sincerely.
5. **Meaning reveal** — "this posy says…" (composed from the chosen flowers). *Signature moment.*
6. **Send** — share sheet + iMessage; copy link.
7. **Receive / unfold** — animated open, card, meaning, "press it" + "reply."
8. **Exchange thread** — a back-and-forth of posies + letters with one person.
9. **Settings** — palette (light/night), iCloud toggle, manage widget.

## 7. Technical architecture

### Targets (one Xcode project)
- **prssd** — main SwiftUI app.
- **prssd Messages** — iMessage app extension (send/receive posies as bubbles).
- **prssdWidget** — WidgetKit extension.
- **App Group** (`group.com.graispect.prssd`) — shared container so app + extension + widget read the same local store.

### Data model (Codable, versioned)
```
Posy      { id, createdAt, senderName?, stems:[Stem], wrap, greenery, cardTo, cardBody, cardFrom }
Stem      { flowerID, x, y, scale, rotation }
Exchange  { personKey, entries:[Entry] }   // local garden
Entry     { posy, direction:(sent|received), openedAt }
```
Flowers themselves are a **static local catalog** (id → name, meaning, art asset). No network needed to render anything.

### The link round-trip (the no-backend magic)
1. Encode `Posy` → JSON → **compress** (zlib) → **base64url**.
2. Wrap in a **Universal Link**: `https://graispect.com/prssd/p/#<payload>`
   - `#fragment` keeps the payload client-side (never hits a server, never logged, more private).
   - Associated Domains entitlement → link opens the app directly if installed.
3. **No app?** The static page at `graispect.com/prssd/p/` reads the fragment in JS and renders the same posy from a small shared asset bundle. Static hosting = free, already your domain.
4. **Reply** is the identical mechanism in reverse: recipient's letter/posy → new link → back to sender. Self-contained, so no server ever stores state.
5. Size guard: keep payloads small (IDs + transforms, not images). Target < 1.5 KB so links stay shareable everywhere.

### iMessage extension
- Send as `MSMessage` with a custom layout (posy thumbnail + "a posy for you").
- Tap in-thread → opens the extension's compact/expanded view → same decoder as the app.
- Reply bubble posts back into the same conversation. Apple delivers it — zero infra.

### Widget — A then B
- **A (v1, free, local):** widget reads "latest received posy" from the **App Group** store. Updates whenever the recipient opens a link/bubble (app writes → `WidgetCenter.reloadAllTimelines()`). Fully offline.
- **B (v1.1, still free, Apple-hosted):** **CloudKit**.
  - Sender writes a lightweight `PosyRecord` to a **shared/public zone** keyed to the recipient.
  - Recipient's widget/app subscribes → posy **auto-appears** on their home screen without opening anything.
  - Cost: **$0** — CloudKit's free tier is huge and Apple runs it; no server, no maintenance. This is the one "backend" that honors the no-bill/no-bother rule.
  - Requires: both users have the app + iCloud on. Graceful fallback to (A) otherwise.

### Rendering
- Reuse the graiii shared-CIContext / Metal pattern where useful, but posies are mostly vector compositing — likely pure SwiftUI `Canvas`/`Image` layering, which keeps the widget lightweight.

## 8. Privacy & cost

- Payload lives in the URL **fragment** → not sent to or logged by any server; the static viewer processes it locally in the browser.
- Garden + exchanges stored **on-device** (App Group), optional iCloud sync only if the user opts in.
- No accounts, no analytics backend, no ad SDKs. **Running cost: $0. Maintenance: none** beyond occasional app updates. Matches the graiii privacy roadmap (genuinely private, not private-looking).

## 9. Scope

**v1 (ship):** curated flower set + floriography, build/arrange/card, meaning reveal, send via link + iMessage, receive + unfold, reply loop, on-device garden, **local widget (A)**, static web viewer for app-less recipients, light/night themes.

**v1.1:** **CloudKit auto-appear widget (B)**, lock-screen widget, Live Activity "a posy is on its way."

**Later:** animated "growing" posies, seasonal/limited blooms, sound, Android reach (web viewer already covers non-iOS recipients read-only), pressed-flower export to Photos for your Remotion marketing pipeline.

## 10. Open questions for mk

1. Final flower list — approve §3 additions or trim.
2. Any meaning you want reworded (these will show to real recipients).
3. Where does the app live — new standalone repo, or under an existing graiii umbrella?
4. Bundle id / display name confirm: **prssd**, `com.graispect.prssd`?
5. Do you want to draw the flowers yourself (your aesthetic) or should I generate placeholder art to build against first?
```
