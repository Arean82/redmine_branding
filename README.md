# Branding – logo and favicon for Redmine

Redmine has no setting for a logo, and the favicon only comes from the theme. This
plugin adds both – managed under *Administration → Plugins → Branding → Configure*
(with an optional **Show in Administration menu** toggle under *General → Options*), without server access and
independent of the selected theme:

- **Logo in the header** before the page title; on mobile before the project selector.
- **Text logo fallback** – a text logo (optionally with its own text colour and a
  different colour for the first letter) is used when no image is uploaded or when
  "Text" is chosen as logo type.
- **Logo position** – left (default) or centered in the header.
- **Logo sizes** – a pixel box for the header and for the login page. Larger images are
  scaled down inside it, smaller ones keep their size, the aspect ratio is preserved.
- **Dark-mode logo** – an optional second file shown when the operating system asks for
  a dark colour scheme, or when a dark-mode plugin sets `html.dark-mode`.
- **Logo link** – where the logo points to (home, my page, projects or a custom
  address), as a default for everyone and, if they like, per user under *My account*;
  optionally opening in a new tab.
- **Login page** – logo (with manual position), custom welcome title, custom
  welcome content panel with optional translucent dark overlay, split two-column
  layout, and background image with fit options (cover, contain, center, tiled).
- **Universal UI / Theme** – optional global skin (navy top bar, rounded sub-nav
  pill bar, accent buttons, card-style tables) with 8 editable colour pickers,
  copy buttons, and a **Reset** button under the **UI / Theme** tab, plus an
  independent **Move Admin menu to top bar** toggle with grouped dropdowns.
- **Favicon** – replaces the theme's favicon.
- **White-label app name** – the application name in page titles, the header, feeds
  and mail subjects, applied on the server.
- **Notice bar** – a text above the header on every page (information, warning or
  important), basic HTML allowed.
- **Custom footer** – replaces Redmine's footer, with the Redmine version if wanted.
- **Hide *Administration → Information*** – the menu item is skipped while the menu
  is rendered.
- **Help (?) menu** – rename, re-point or hide the entry, server-side; the old extra
  entries of themes are still handled.
- **Custom CSS** – added after the theme's stylesheets; external `url()` references
  are removed unless explicitly allowed.
- **Web-app manifest** – name, colour and icons for "add to home screen", plus
  `theme-color` and `apple-touch-icon`.
- **Mail branding** – the logo in the header of notification mails, without touching
  the administrator's own mail header.
- **Export and import** – settings and images as one JSON file, e.g. for a second
  instance.
- **Change log** – who changed what and when, visible on the settings page.
- **Permission** – `manage_branding`; administrators have it, it can also be given to
  a role that should manage branding without full admin rights.
- **JSON API** – a public descriptor of name, colours and logo URLs, plus authenticated
  export and import over HTTP (see *JSON API* below).
- **RTL ready** – layout uses logical properties, so right-to-left interfaces mirror.
- **Locales** – English, German, French, Spanish, Portuguese (Brazil), Russian,
  Chinese and Japanese.

Tested with Redmine's themes Default, Alternate and Classic, and with
[Klar](https://github.com/stbt-de/redmine-klar-theme), which styles the logo itself.

## Screenshots

*Shown with the [Klar theme](https://github.com/stbt-de/redmine-klar-theme) and example data.*

Logo in the header:

![Logo in the header](docs/screenshots/header.png)

| Login page | Login page on mobile |
| --- | --- |
| ![Login page with logo](docs/screenshots/login.png) | ![Login page on mobile](docs/screenshots/mobile-login.png) |

Settings under *Administration → Branding*:

![Branding settings](docs/screenshots/settings.png)

## Installation

The folder in `plugins/` must be named `redmine_branding`.

**Release zip:** download `redmine-branding-v*.zip` from the
[releases](https://github.com/stbt-de/redmine-branding/releases) and unpack it in the
`plugins/` directory (it contains the folder `redmine_branding/`).

**Or clone:**

```
cd /path/to/redmine/plugins
git clone https://github.com/stbt-de/redmine-branding.git redmine_branding
```

Restart Redmine. No database migration is needed.

Then, under *Administration → Branding*:

| | Formats | Size |
| --- | --- | --- |
| Logo | PNG, JPG, WebP, GIF, SVG | up to 2 MB, square or wide |
| Logo for dark mode | PNG, JPG, WebP, GIF, SVG | up to 2 MB, square or wide |
| Favicon | ICO, PNG, SVG, WebP, AVIF | up to 512 KB, square |
| Login background | PNG, JPG, WebP, GIF, SVG | up to 4 MB |

The settings need the permission `manage_branding`. Administrators always have it; it
can be granted to a role under *Administration → Roles and permissions* so that
branding can be managed without full admin rights.

Logo link: default "My page" (anonymous visitors go to the home page). A custom
address may be relative to the installation (`/projects/internal`) or start with
`https://`. Users can pick home, my page, projects or a custom address of their own
in their preferences (*My account*); without a valid address the default applies.

The interface is available in English, German, French, Spanish, Portuguese (Brazil),
Russian, Chinese and Japanese.

### Tested with

| Redmine | Ruby | Rails | Checked |
| --- | --- | --- | --- |
| 7.0.3 | 4.0.10 | 8.1.4 | integration tests; in the browser with the themes Default, Alternate, Classic and Klar (desktop, mobile, login page) |
| 6.1.6 | 3.4.13 | 7.2.4 | integration tests; in the browser with the same themes |
| 6.0.12 | 3.3.14 | 7.2.3.2 | integration tests |

The plugin requires Redmine 6.0 or later.

## How it works

- Files are stored in Redmine's files directory (`files/redmine_branding/`) and are
  therefore backed up together with attachments. Their description (file name, type,
  checksum) is kept in the plugin settings.
- They are served at `/branding/logo`, `/branding/logo_dark`, `/branding/favicon` and
  `/branding/login_background` – publicly, because they are needed on the login page.
  With the checksum in the URL, browsers may cache them for a long time; a new file
  gets a new URL. The web-app manifest is at `/branding/manifest`.
- The file type is detected from the content, not the name. SVG files are served with
  `Content-Security-Policy: sandbox`, so embedded scripts do not run.
- The favicon replaces Redmine's own favicon tag (no second tag next to it).
- The user preference is stored like Redmine's own preferences.
- The white-label name is a prepended module on `Setting.app_title`, so page titles,
  the header, feeds and mail subjects all use it. Consequence: the *App title* field
  under *Administration → Settings → General* shows the active name, and saving that
  page unchanged writes it into Redmine's own setting. Without a white-label name
  `app_title` is left untouched.
- The custom CSS goes into a `<style>` block with every `</` removed; the custom
  footer has unsafe elements such as `<script>` removed together with their content
  and then runs through Rails' `sanitize` for the attributes. The footer is written
  once (not appended to twice). The help addresses are validated like the logo link,
  and a field that the form does not submit keeps its stored value.
- The help entry is patched where Redmine creates it (`MenuItem` for label and target,
  the menu renderer for visibility), so it never reaches the HTML when hidden. Only the
  additional entries that themes add are handled by a small script.
- The logo box is passed to the page as CSS variables; the image uses `max-height`/
  `max-width` with `width:auto;height:auto`, so a large file is scaled down and a small
  one is left alone. The dark variant is a second image; CSS shows it on
  `prefers-color-scheme: dark` or `html.dark-mode`.
- Colours from the settings (text colour, first-letter colour, theme colour) are
  validated as `#rrggbb`; anything else is ignored.
- The text logo is rendered by the header script (from `<meta name="branding-logo-text">`)
  and by the server on the login page.
- Changes to files and options are appended to `files/redmine_branding/audit.log`
  (one JSON line each, last 500 kept) – no database migration, backed up with the
  attachments.
- The export is a JSON file with the settings and the images as Base64; the import
  accepts only known keys and validates every value like the form does.

### For theme authors

Every page names the logo and its link target in meta tags:

```html
<meta name="branding-logo-link" content="/my/page" data-label="My page">
<meta name="branding-logo-link-target" content="_self">
<meta name="branding-logo-position" content="left">
<meta name="branding-logo" content="/branding/logo?v=…">
<meta name="branding-logo-dark" content="/branding/logo_dark?v=…">
<meta name="branding-logo-text" content="Synora">
<meta name="theme-color" content="#1e293b" data-branding-dark="#0f172a">
```

`branding-logo-link`, `branding-logo-link-target` and `branding-logo-position` are
always present; `branding-logo` only when an image logo is shown,
`branding-logo-dark` only when a dark variant exists, `branding-logo-text` only when the
text logo is active. The logo is inserted as two `<img>` elements (light and dark) and
CSS decides which one is shown, so the theme does not have to switch them itself even
for dark-mode plugins that set `html.dark-mode`. `branding.js` inserts the logo as
`a.branding-logo` into the header (with `branding-logo-center` when centered). A theme
that wants to render the logo itself sets, when its script loads,

```js
document.documentElement.setAttribute('data-branding-logo', 'theme');
```

– the plugin then inserts nothing and the theme reads the meta tags. The login page
logo (`.branding-login-logo`), the custom welcome title (`.branding-login-title`, an
`h2`) and the login background (`.branding-login-background`) are always rendered by
the plugin; their base styles are wrapped in `:where()` so themes can override them
without a specificity fight.

## JSON API

All endpoints use the `json` format; authentication is Redmine's API key
(`X-Redmine-API-Key`), with `Setting.rest_api_enabled?` turned on for the two
authenticated endpoints.

| Method | Path | Auth | Purpose |
| --- | --- | --- | --- |
| `GET` | `/branding.json` | public | Descriptor: `app_name`, `theme_color`, `theme_color_dark`, `logo_type`, `logo_position`, `logo_text`, `logo`, `logo_dark`, `favicon`, `login_background`, `logo_link`, `logo_link_target`, `manifest_url` |
| `GET` | `/branding/export.json` | API key + `manage_branding` | Same JSON as the export file (format 1): settings and images as Base64 |
| `POST` | `/branding/import.json` | API key + `manage_branding` | Body is the export JSON (or the same fields form-encoded) |

A public descriptor example:

```json
{
  "app_name": "Synora Workspace",
  "theme_color": "#1e293b",
  "theme_color_dark": "#0f172a",
  "logo_type": "image",
  "logo_position": "left",
  "logo_text": null,
  "logo_link": "my_page",
  "logo_link_target": "self",
  "logo": {"url": "/branding/logo?v=0123456789abcdef", "content_type": "image/png", "digest": "0123456789abcdef", "bytes": 1234},
  "logo_dark": null,
  "favicon": null,
  "login_background": null,
  "manifest_url": "/branding/manifest"
}
```

Export and import reuse `RedmineBranding::Portable`, so the HTTP payload and the file
from the settings page are byte-identical. The import result is
`{"imported": {"settings": 12, "assets": 1}, "errors": []}`; a malformed file returns
`422`.

```bash
curl -H "X-Redmine-API-Key: $KEY" https://redmine.example.com/branding/export.json > branding.json
curl -X POST -H "X-Redmine-API-Key: $KEY" -H "Content-Type: application/json" \
     --data-binary @branding.json https://redmine.example.com/branding/import.json
```

## Development

Tests run against Redmine's own test suite. In a container (Docker required):

```bash
dev/run-tests.sh                        # Redmine 7.0
REDMINE_VERSION=6.1 dev/run-tests.sh    # another version
```

Or directly against a Redmine checkout with the plugin in `plugins/`:

```bash
RAILS_ENV=test bundle exec rails redmine:plugins:test NAME=redmine_branding
```

The JavaScript is tested against a DOM in Node:

```bash
npm ci
npm test
```

The same tests run in GitHub Actions (`.github/workflows/tests.yml`) for Redmine
7.0, 6.1 and 6.0 on SQLite, next to jobs that check the Ruby syntax, compile the
ERB templates, verify that every locale file carries the same keys and run the
JavaScript tests. Pushing a `v*` tag builds the release zip and attaches it to the
GitHub release (`.github/workflows/release.yml`); the version in `init.rb` must
match the tag.

Code comments are written in German.

## Version history

The full list, including every fix, is in [`CHANGELOG.md`](CHANGELOG.md).

### 1.3.1

New features and fixes:

- **Text logo fallback** – text logo with optional text colour and a separate colour
  for the first letter; used when no image is uploaded or "Text" is chosen.
- **Logo position** – left or centered in the header.
- **RTL support** – spacing uses logical properties, so right-to-left interfaces mirror.
- **JSON API** – public descriptor at `GET /branding.json`, authenticated
  `GET /branding/export.json` and `POST /branding/import.json`.
- **Dark-mode interop** – the logo switches on `prefers-color-scheme` *or*
  `html.dark-mode` (dark-mode plugins), with a matching dark `theme-color`.
- **More locales** – French, Spanish, Portuguese (Brazil), Russian, Chinese, Japanese.
- Colours are validated as `#rrggbb`.

### 1.3.0

New features:

- **Logo sizes** – configurable pixel box for the header and the login page; larger
  images are scaled down, smaller ones keep their size, the aspect ratio is preserved.
- **Dark-mode logo** – a second file shown when the system asks for a dark scheme.
- **Login background image**, **notice bar** (information, warning, important).
- **Web-app manifest** with `theme-color` and `apple-touch-icon`.
- **Mail branding** – the logo in the header of notification mails.
- **Export and import** of all settings and images as one JSON file.
- **Change log** on the settings page: who changed what and when.
- **Permission** `manage_branding` instead of admin-only access.
- **Logo link target** – same tab or new tab.
- **Custom CSS** – `url(http…)` and `@import` are removed unless explicitly allowed.
- **SVG uploads** are sanitised (scripts, event handlers and `javascript:` links are
  removed) before they are stored.
- **Help (?) menu** – label, target and visibility are set on the server.

### 1.2.1

- Custom footer: `<script>` blocks are removed together with their content.
- Hiding the help menu no longer wipes stored labels and addresses.
- `</` can no longer close the custom CSS style block.
- The login welcome title is rendered by the server, not injected by JavaScript.
- All texts translated (English, German); the settings page is one valid form again.

### 1.2.0

White-label suite:

- White-label app name in page titles, header, feeds and mail subjects.
- Custom footer, optionally replacing Redmine's footer, with the Redmine version.
- Hide *Administration → Information*.
- Help (?) menu: rename, re-point or hide its entries; custom CSS.
- Custom welcome title on the login page.

### 1.1.0

- Users can point the logo at a custom address of their own in *My account*, not only
  at home, my page or projects.

### 1.0.1

- Screenshots in the README, small documentation fixes.

### 1.0.0

- First release: logo in the header, logo on the login page, favicon, logo link.

## License

MIT, see [`LICENSE`](LICENSE).

