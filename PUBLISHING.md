# Sharing wordr beyond our phones

Notes from 2026-12-10, before any decision. Nothing here has been done
yet.

## Today: free Apple ID

wordr is installed from Xcode (README, "Building for iOS"). With a free
Apple ID ("Personal Team"):

- The app stays on the phone after unplugging and works offline: the
  word lists and daily words are built in, and games and stats are saved
  on the phone.
- It stops opening after **7 days**. Renew by plugging the phone in and
  pressing Run in Xcode; saved games and stats are kept (deleting the
  app erases them).
- Each new phone: plug it in, Trust the Mac, turn on Developer Mode
  (Settings › Privacy & Security), select it in Xcode, Run, then on the
  phone trust the developer (Settings › General › VPN & Device
  Management).

## The Apple Developer Program ($99 a year)

Paying gives three things:

1. **Our own phones:** installs from Xcode last a year, not 7 days.
2. **TestFlight:** share builds with up to 10,000 people by link or
   invitation. Lighter review than the App Store; each build expires
   after 90 days, so upload a new one now and then (a few minutes).
   Probably the easiest way to share with family and friends, and a good
   trial before the App Store.
3. **The App Store:** a free app costs nothing beyond the membership.

## The App Store: the risk

Apple's review rejects copies of popular apps (guideline 4.1,
"Copycats") and repetitive apps in crowded categories (4.3, "Spam").
In January 2022 Apple removed many clones of the NYT word game, most of
which copied its name and look.

wordr has its own name, colours, square-and-round tiles, word lists, and
4-7 letter lengths, but the core game is the same, and there are many
similar games on the store. It would likely pass, but that is a
judgement, not a certainty. If rejected: appeal, or make it stand apart
further.

Never use the NYT game's name, colours, or answer list, in the app or
its store listing (see CLAUDE.md).

## The App Store: what a submission needs

- [ ] **Privacy policy URL**, required even for an app that collects
      nothing. A short page (GitHub Pages is enough): wordr collects no
      data; everything stays on the phone.
- [ ] **App Privacy answers** in App Store Connect: "Data Not
      Collected".
- [ ] **Encryption:** add `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption
      = NO` to the target's build settings, so each upload skips the
      export-compliance question. wordr uses no encryption.
- [ ] **Acknowledgements** in the About screen (see below).
- [ ] **Screenshots** in Apple's required sizes (6.9" and 6.5" iPhone,
      at least). These can be taken in the simulator; Debug builds take
      `-show result` and `-show about` to open those screens.
- [ ] **Listing:** name, subtitle, description, keywords, category
      (Games › Word), age rating (4+ expected), support URL or email.
- [ ] **Name:** "Wordr" must be unused on the App Store and should not
      clash with a trademark; check before submitting. Fallback: a
      longer name such as "Wordr: Daily Word".
- [ ] **Seller:** the store shows the account holder's legal name.
      EU law (the Digital Services Act) requires saying whether you are
      a "trader"; a free hobby app normally is not, but the question
      must be answered. Traders must publish an address and phone
      number.
- [ ] **Bundle ID:** `io.github.kyclark.wordr`, registered to the
      paid team.
- [ ] **Version:** `MARKETING_VERSION` (now 0.1) and
      `CURRENT_PROJECT_VERSION` (raise it for every upload) in the
      project.
- [ ] **Release build:** in Xcode, Product › Archive, then Distribute
      App › App Store Connect (TestFlight uses the same upload).

## Licences and credits

- **Word lists:** the ESDB (SCOWL) notice must go with them; the About
  screen shows it in full (`word_list_notice()`, from
  `words/SCOWL-COPYRIGHT`). The LDNOOBW list was only used to filter
  answers and is not shipped.
- **wordr's own code:** BSD-3-Clause (`LICENSE`).
- **Rust libraries built into the app:** all MIT, Apache-2.0, or
  similar permissive licences, except **UniFFI** (`uniffi`,
  `uniffi_core`, and related crates), which is **MPL-2.0**. MPL-2.0
  applies per file: using it unmodified is fine, as long as the app
  includes its licence notice and says where its source is
  (https://github.com/mozilla/uniffi-rs). The permissive licences also
  ask for their copyright notices.
- To do before shipping: generate the full list of the libraries
  compiled for iOS (`cargo tree --target aarch64-apple-ios -e normal`
  shows them, mixed with build-time ones; a tool such as `cargo about`
  can collect the licence texts), and show it as an Acknowledgements
  section or screen in About.
