# Changelog

All notable changes to this plugin. The format follows
[Keep a Changelog](https://keepachangelog.com/); versions follow
[Semantic Versioning](https://semver.org/).

## [1.3.3]

### Added

- **UI / Theme** tab (`ui_theme_enabled`, default off) with 8 editable color
  pickers + copy buttons + **Reset** button (top bar, header bar, rounded sub-nav
  pill bar, accent/button, page surface, sidebar, card, text) in a responsive
  auto-fit grid.
- **Move Admin menu to top bar** (`ui_admin_top_nav`, independent toggle) grouping
  admin links into **Core / Configuration / Plugins / System** dropdown menus with
  inline SVG icons, hiding the Admin sidebar and expanding content to full width.
- Login page branding options under **Login & CSS**:
  - Background fit (`login_background_fit`: `cover`, `contain`, `center`, `repeat`)
  - Two-column split layout (`login_layout`: `default`, `split`)
  - Manual logo position (`login_logo_position`: `above_form`, `in_panel`, `left`, `center`, `right`)
  - Custom welcome content panel (`custom_login_content`) with optional translucent
    dark overlay (`login_content_overlay`).
- Pure-CSS pill toggle switches across all settings forms.
- Responsive card grids for **UI / Theme** toggles, **Help (?) menu** entries, and
  **Export and import**.
- Localization keys moved into `config/locales/en.yml`.
- Explicit `id` attributes on all settings fieldsets and server-side validation for
  all 8 UI theme color keys (`COLOR_OPTIONS`).

### Fixed

- Help (?) menu dropdown hiding now targets `additionals`'s exact `.help_item_*`
  classes inside `#top-menu ul.menu-children` and hides the `<hr>` separator when
  both admin items are off.
- Added `.html_safe` to `tag.style(...)` calls in `hooks.rb` so `>` selectors are
  no longer HTML-escaped to `&gt;`.
- Gated `hide_help_menu` and individual Help (?) menu rules behind the master
  **Customize the help (?) menu** toggle (`rebrand_help_menu`).
- Disabled Help (?) menu cards keep their label/URL inputs visible, disabled, and
  grayed out.
- Made Help (?) menu entries dynamic via `RedmineBranding::HelpMenu.available_entries`
  and defaulted `help_macros_enabled` to `'0'`.
- Fixed **Logo sizes** inline **Height** / **Width** labels and side-by-side layout.
- Fixed asset upload card hint alignment (`margin-left: 0`).
- Preserved `/settings/plugin/redmine_branding` return URL after save/upload/remove.
- Kept **Last changes** audit limit at `10`.

## [1.3.2]

### Added

- **Plugins → Branding → Configure** link now renders the Branding settings page
  directly at `/settings/plugin/redmine_branding` via `SettingsController.prepend`
  (no intermediate page, no generic Apply button, and all uploads stay intact).
- Toggle **Show in Administration menu** (`show_in_admin_menu`, default off) under
  **General → Options**.
- Tabbed Branding settings UI: **Assets**, **General**, **Layout**, **Login & CSS**,
  and **Import / Export & Log** with URL hash persistence.
- Two-way synced native color pickers next to all 4 hex color inputs (`theme_color`,
  `theme_color_dark`, `logo_text_color`, `logo_first_letter_color`).

### Fixed

- Replaced cramped `tabular` float layout with a `260px | 1fr` CSS grid so labels
  no longer clip or overlap checkboxes.
- Fixed Import button alignment in **Import / Export & Log**.
- Centered empty audit log message (`Nothing recorded yet.`).
- Prevented Redmine's default autofocus from scrolling down the settings page on load.
- Fixed literal `&rarr;` entity in `field_branding_hide_admin_info` (`en.yml`).

## [1.3.1]

### Added

- Text logo fallback: a text logo (with optional text colour and a different colour
  for the first letter) is used when there is no image or when "Text" is chosen.
- Logo position: left or centered in the header.
- RTL support: spacing and positions use logical properties, so RTL interfaces
  (`dir="rtl"`) mirror correctly.
- JSON API (format `json`, see README):
  - `GET /branding.json` – public descriptor: app name, colours, logo URLs, text
    logo, manifest URL.
  - `GET /branding/export.json` – full export, needs an API key with
    `manage_branding`.
  - `POST /branding/import.json` – import, same format as the export file.
- Dark-mode interop: the logo is rendered as a light and a dark image and switched
  by `prefers-color-scheme` or `html.dark-mode` (the class used by dark-mode
  plugins), with a matching dark `theme-color`.
- Locales: fr, es, pt-BR, ru, zh, ja – in addition to en and de.

### Changed

- The custom CSS and HTML sanitising is unchanged; the new colour settings are
  validated as `#rrggbb`.

## [1.3.0]

### Added

- Logo sizes: a configurable pixel box for the header and the login page. Larger
  images are scaled down inside it, smaller ones keep their size, the aspect ratio
  is preserved.
- Optional dark-mode logo, shown via `prefers-color-scheme` (no JavaScript needed).
- Login background image, reusing the existing upload pipeline.
- Notice bar above the header in three styles (information, warning, important).
- Web-app manifest at `/branding/manifest` with `theme-color` and `apple-touch-icon`.
- Mail branding: the logo in the header of notification mails; the administrator's own
  mail header stays unchanged.
- Export and import of all settings and images as one JSON file.
- Change log on the settings page (who changed what, when), kept in
  `files/redmine_branding/audit.log`.
- Permission `manage_branding`, so branding can be delegated without full admin rights.
- Logo link target: same tab or a new tab.
- Custom CSS: `url(http…)`, `url(//…)` and `@import` are removed unless the
  administrator explicitly allows external references.
- SVG uploads are sanitised (scripts, event handlers and `javascript:` links are
  removed) before they are stored.
- WebP and AVIF accepted for the favicon.
- JavaScript tests (jsdom) and a GitHub Actions job for them.

### Changed

- The help (?) entry is handled on the server: label and target come from the
  settings, hiding it removes it from the HTML instead of hiding it with CSS.
  The extra entries that themes add are still handled by a small script.
- The settings page is grouped into sections (options, sizes, footer, notice bar,
  help menu, login page, mail and app, custom CSS, export/import, change log).
- The exported settings and images are validated on import like the form does.

### Fixed

- The custom CSS can no longer close its `<style>` block with `</`.
- `<script>` blocks in the custom footer are removed together with their content.

## [1.2.1]

### Fixed

- Custom footer: `<script>` blocks are removed together with their content (Rails'
  `sanitize` alone kept the text as visible content).
- Hiding the help menu no longer wipes the stored help labels and addresses.
- `</` can no longer close the custom CSS style block.
- The login welcome title is rendered by the server instead of being injected into the
  form by JavaScript.
- All texts are translated (English and German); the settings page is one valid form
  again.

## [1.2.0]

### Added

- White-label app name in page titles, header, feeds and mail subjects.
- Custom footer, optionally replacing Redmine's footer, with the Redmine version.
- Hide *Administration → Information*.
- Help (?) menu: rename, re-point or hide its entries.
- Custom welcome title on the login page.
- Custom CSS.

## [1.1.0]

### Added

- Users can point the logo at a custom address of their own in *My account*, not only
  at home, my page or projects.

## [1.0.1]

### Changed

- Screenshots in the README, small documentation fixes.

## [1.0.0]

### Added

- Logo in the header, logo on the login page, favicon, logo link.
