# Changelog

All notable changes to Pitch are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.3.0] — 2026-12-12

### Added

- **Refresh display after wake**, a new item in the gear menu below Start at
  login, off until you tick it. Three seconds after the Mac wakes, each display
  switches to a neighbouring resolution for one second and back again, for a
  screen that comes out of sleep looking wrong until the resolution is changed
  by hand. Neither switch is saved, and it is skipped while a change is waiting
  to be kept or reverted, and on mirrored displays.

### Changed

- The resolution list no longer shows a normal resolution when the same size is
  available in HiDPI. It is still shown while you are on it, or when it offers a
  higher refresh rate than the HiDPI one. `displayctl list` is unchanged.

## [1.2.5] — 2026-10-22

### Fixed

- An LG monitor that had slept stayed on software dimming even after Pitch asked
  again. The monitor ignores the first DDC message it receives after being idle
  and answers an empty "nothing to say" reply, so the brightness check never saw
  a value. Pitch now sends each DDC message twice, 10 ms apart, which the monitor
  answers straight away. This was the real cause behind 1.2.4's symptom; the
  repeated checks added there stay, for monitors that are merely slow to wake.

## [1.2.4] — 2026-10-22

### Fixed

- After the computer slept, an external monitor could come back on software
  dimming instead of its own brightness, and stay there. The first check after
  wake is made before some monitors answer DDC, and the result was kept until
  the next display change. Pitch now asks again at 2, 5, 10, 20 and 40 seconds,
  and whenever the panel is opened, and switches to the monitor's own
  brightness as soon as it answers.

## [1.2.3] — 2026-10-21

### Changed

- The gear menu labels are in sentence case: Display arrangement…, Start at
  login, Check for updates automatically and Restore defaults.

## [1.2.2] — 2026-10-21

### Fixed

- The gear menu opened over the gear and the pointer when the panel was tall
  enough to leave no room below it. It now opens above the gear in that case.

## [1.2.1] — 2026-10-21

### Added

- Automatic updates, using Sparkle as Sniffcast does. A **Check for Updates
  Automatically** item with a tick sits under Start at Login in the gear menu.
  It is on by default; untick it to stop Pitch checking. Updates are signed
  with an EdDSA key and offered in Sparkle's own window, never installed
  silently.

### Fixed

- The brightness slider's unfilled track was invisible on the menu's blur
  material. Both parts of the track are now drawn, with the fill in the same
  colour as the checkmarks.
- A monitor that answers a DDC brightness read with the DDC/CI null-message
  header (the LG UltraFine does) is no longer sent to software dimming.

## [1.2.0] — 2026-10-21

### Added

- A brightness slider for each display, in the panel under the display
  picker. Apple panels use DisplayServices, third-party monitors use DDC/CI,
  and anything else falls back to software dimming (labelled "Dimming", with a
  20% floor). Writes are paced per display so a fast drag ends on the value
  you stopped at, and each display moves independently.
- `displayctl brightness list|get|set`, and a Brightness section in
  `displayctl doctor`.
- A monitor whose brightness can't be read back remembers the last level you
  set. Pitch never reapplies it at launch or wake.
- Software dimming is handed back to the system on quit, only if Pitch dimmed
  something.

### Known limitations

- The brightness backends have been tested against fakes only. No real write
  has been verified on hardware yet; see `docs/milestone-3-carry-forward.md`.

## [1.1.0] — 2026-09-18

### Added

- The dots marking the last three resolutions picked on a display now survive
  a quit, a reboot and a replug. Displays are matched by their CoreGraphics
  UUID, falling back to vendor, model and serial from the EDID. When two
  panels can't be told apart, Pitch shows no dots rather than guess.

### Fixed

- The app icon no longer sits inside a grey frame on macOS 26 and later. It is
  now an Icon Composer icon, so the system draws the shape and the glass
  lighting itself, with a generated fallback for older systems.

## [1.0.0] — 2026-09-06

First public release.

### Changed

- **The app is now called Pitch.** It was Crisp during development, until
  [didriksg/Crisp](https://github.com/didriksg/Crisp) turned up — an
  established macOS menu bar app for HiDPI scaling, in the same niche and with
  a few thousand stars. Two apps that do the same thing under the same name
  help nobody. *Pitch* is pixel pitch: the thing this app changes.
- The bundle identifier is now `com.houlanyit.Pitch`, and the version is 1.0.0.
  Both changed before anything shipped, so nothing in the field carries the old
  values — but a copy registered as a login item under a previous identifier
  will not be recognised by this build and should be re-enabled from Settings.

### Fixed

- The confirm-or-revert countdown now runs in the `.common` run loop mode.
  Installed in the default mode, it stopped firing while a menu was open or
  while the confirmation panel was being dragged — freezing both the visible
  countdown and the automatic revert behind it.
- Clicking **Keep** on a change the system then refuses now reverts, instead of
  leaving the display on an unconfirmed mode with nothing left to take it back.
  This matches what `displayctl set` has always done in the same situation.
- The settings menu turns `autoenablesItems` off, so items it disables stay
  disabled. Under AppKit's default, **Start at Login** rendered as a live,
  clickable toggle in the one state — waiting for the user's approval of the
  login item — where clicking it cannot work.
- The countdown timer no longer captures `self` strongly.
- Seventeen test assertions written as `#expect(x == true / == false)` never
  checked anything, because of a macro defect in `swift-testing` 0.99.0 under
  the current compiler. All of them have been rewritten, and the defect is
  pinned by a test. See [CONTRIBUTING.md](CONTRIBUTING.md).

- The Pitch version line at the foot of the settings dropdown drew at a fixed
  11pt while every other item followed the user's menu font, so it read as a
  different size. It now uses the menu font and differs only in colour.

### Added

- `README.md`, `CONTRIBUTING.md`, this changelog, and an MIT `LICENSE`.

## [0.1.0] — never published

The first working version, developed in this repository but never released.

- Menu bar panel listing every usable mode per display, HiDPI and Normal in
  separate columns, with a checkmark on the current mode and a dot on the last
  three picked.
- A display picker across the top of the panel, named and numbered, shown even
  with a single display attached.
- Fifteen-second confirm-or-revert on every change, with Revert as the default
  button and Keep on ⌘K.
- Settings dropdown: Display Arrangement (two or more displays), Start at Login
  via `SMAppService`, and Restore Defaults.
- `displayctl` — `list`, `set`, `restore`, `doctor` — sharing the same engine
  and serving as the blind-recovery path.
