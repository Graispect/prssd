# prssd — App Store listing (v1.1 update)

Everything below is copy-paste ready for App Store Connect. Character limits noted.

> **This is an update, not a new app.** prssd 1.0 is already approved/live, so v1.0
> is "closed." Ship as **1.1 (build 2)**. In App Store Connect you add a **new
> version (1.1)** to the existing app — you do NOT create a new app record.

---

## App name  *(max 30)*
```
prssd
```

## Subtitle  *(max 30)*
```
a bouquet, and a letter back
```

## Promotional text  *(max 170 — editable anytime without a new build)*
```
press someone a bouquet that means something. arrange it, wrap it, seal it in wax, and send the whole thing as one link. no account, no server — the bouquet is the link.
```

## Description  *(max 4000)*
```
press someone a bouquet.

prssd is a tiny, quiet way to send someone flowers that mean something — a pressed bouquet you arrange by hand, wrap, tie, and seal into a letter. no account. no server. the whole bouquet lives inside a single link.

pick your blooms. every flower is drawn in code, so it's crisp and alive — a sunflower for "unbothered," forget-me-nots for "stay," a daisy for "honest." arrange them, choose your wrapping paper and ribbon, write a card in your own paper and ink, and seal the envelope with wax.

send the link however you like. when they open it, the bouquet unfolds, the wax seal breaks, and your card rises out of the envelope. they can press it into their own garden to keep forever — and write you a letter back.

— code-drawn flowers, no photos: every bloom is unique, and some come in season
— each flower carries its own meaning
— wrap, ribbon, paper and ink: make every bouquet yours
— a sealed envelope, a wax swirl, and a letter back
— a garden that keeps every bouquet you've been sent
— works right inside Messages
— no account, no tracking: nothing leaves your phone — the bouquet is the link

made by graispect.
```

## Keywords  *(max 100, comma-separated, no spaces)*
```
flowers,bouquet,pressed,letter,gift,floriography,love,friendship,keepsake,garden,note,card
```

## URLs
- **Support URL** (required): `https://graispect.com`  ← confirm this page exists / add a prssd support section
- **Marketing URL** (optional): `https://graispect.com/prssd`
- **Privacy Policy URL** (required): `https://graispect.com/prssd/privacy`  ← ⚠️ MUST exist before submit; create a short page

---

## Categories
- **Primary:** Lifestyle  *(matches the app's LSApplicationCategoryType)*
- **Secondary:** Social Networking  *(optional — fits "send/receive")*

## Age rating
- **4+** — no objectionable content. Answer "None" to every content question in the age-rating questionnaire.

## Price
- **Free**  *(confirm — no IAP in the build)*

---

## App Privacy  *("Data Not Collected")*
prssd has no backend and no analytics; bouquets travel inside the link only.
- In App Store Connect → App Privacy, select **"Data Not Collected."**
- Data types: **none.**
- Tracking: **No.**

## Export compliance
- Already handled in the build: `ITSAppUsesNonExemptEncryption = NO`, so App Store Connect won't ask the encryption question.

---

## "What's New in This Version"  *(max 4000 — required for the 1.1 update)*
```
the flowers got real.

— hand-drawn veins on the petals, domed sunflower and daisy centers, feathered leaves
— choose your card's paper and ink, and your bouquet's wrapping paper and ribbon
— every bouquet now arrives in a sealed envelope you break open, with a royal-blue wax swirl that's different for every bouquet
— new blooms, some of them in season
— full iPad support
— faster and smoother all over
```

---

## Screenshots you still need to upload
Required sizes (upload at least one 6.9" iPhone + one 13" iPad; others can auto-scale):
- **iPhone 6.9"** (1320 × 2868) — iPhone 16 Pro Max / 17 Pro
- **iPhone 6.5"** (1242 × 2688) — optional fallback
- **iPad 13"** (2064 × 2752) — iPad Pro 13"
- **iMessage app** screenshots — only if you want the Messages app surfaced in its own tab

Good shots to grab: the bouquet builder, the gallery of flowers, a finished bouquet, the sealed envelope + wax swirl, the opened card, the garden.

---

## Submission click-path (what only you can do)
1. **Xcode → Product → Destination → Any iOS Device**, then **Product → Archive.**
2. In the Organizer: **Validate App** (should pass), then **Distribute App → App Store Connect → Upload.** (Signs with your team WZMMUYGPB6.)
3. In **App Store Connect** → the existing **prssd** app → **＋ next to "iOS App"** to add **version 1.1**. Attach the uploaded build, paste the description + the "What's New" above, refresh screenshots if needed.
4. Confirm **App Privacy** (Data Not Collected) and **Age Rating** (4+) still set.
5. **Add for Review → Submit.**

Current version/build is **1.1 (2)**, matched across all three targets. v1.0 was
already approved, which is why we moved to 1.1. If App Store Connect ever rejects a
build number as already used, bump `CURRENT_PROJECT_VERSION` and re-archive.
