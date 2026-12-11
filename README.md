# Branding – logo and favicon for Redmine

Redmine has no setting for a logo, and the favicon only comes from the theme. This
plugin adds both – managed under *Administration → Branding*, without server access and
independent of the selected theme:

- **Logo in the header** before the page title; on mobile before the project selector.
- **Logo link** – where the logo points to (home, my page, projects or a custom
  address), as a default for everyone and, if they like, per user under *My account*.
- **Logo on the login page** above the form (can be switched off), plus a **custom
  welcome title** above the form.
- **Favicon** – replaces the theme's favicon.
- **White-label app name** – the application name in page titles, the header, feeds
  and mail subjects. It is applied on the server, so it holds for every page and for
  every request, not only for the first one. The `<meta name="description">` tag,
  which Redmine hard-codes in its layout, is corrected by a small script.
- **Custom footer** – replaces Redmine's footer. Basic HTML is kept; scripts, event
  handlers and `javascript:` addresses are removed. The Redmine version can be
  appended (on by default).
- **Hide *Administration → Information*** – the menu item is skipped while the menu
  is rendered, so it is not part of the HTML; the page stays reachable by its address.
- **Help (?) menu** – customize or hide the help entries. Entries are matched by
  their address (`redmine.org/guide`, `/help/wiki_syntax`, …), not by their English
  label, so it also works in a German or otherwise translated interface. Addresses
  are validated like the logo link.
- **Custom CSS** – added to every page after the theme's stylesheets. A `</`
  sequence is removed so the style block cannot be closed.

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
| Favicon | ICO, PNG, SVG | up to 512 KB, square |

Logo link: default "My page" (anonymous visitors go to the home page). A custom
address may be relative to the installation (`/projects/internal`) or start with
`https://`. Users can pick home, my page, projects or a custom address of their own
in their preferences (*My account*); without a valid address the default applies.

The interface is available in English and German.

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
- They are served at `/branding/logo` and `/branding/favicon` – publicly, because both
  are needed on the login page. With the checksum in the URL, browsers may cache them
  for a long time; a new file gets a new URL.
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
- The help menu is rewritten by a small script at the end of the page. It matches
  entries by address and marks what it has touched, so a repeated run cannot change
  an entry twice. It runs once per page, not on every DOM change.

### For theme authors

Every page names the logo and its link target in meta tags:

```html
<meta name="branding-logo-link" content="/my/page" data-label="My page">
<meta name="branding-logo" content="/branding/logo?v=…">
```

`branding-logo-link` is always present, `branding-logo` only when a logo has been
uploaded. `branding.js` inserts the logo as `a.branding-logo` into the header. A theme
that wants to render the logo itself sets, when its script loads,

```js
document.documentElement.setAttribute('data-branding-logo', 'theme');
```

– the plugin then inserts nothing and the theme reads the meta tags. The login page
logo (`.branding-login-logo`) and the custom welcome title
(`.branding-login-title`, an `h2`) are always rendered by the plugin; their base
styles are wrapped in `:where()` so themes can override them without a specificity
fight.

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

The same tests run in GitHub Actions (`.github/workflows/tests.yml`) for Redmine
7.0, 6.1 and 6.0 on SQLite, next to a job that checks the Ruby syntax, compiles the
ERB templates and verifies that `en.yml` and `de.yml` carry the same keys. Pushing a
`v*` tag builds the release zip and attaches it to the GitHub release
(`.github/workflows/release.yml`); the version in `init.rb` must match the tag.

Code comments are written in German.

## Version history

### 1.2.1

Fixes and hardening for the white-label suite:

- Custom footer: `<script>` blocks are removed together with their content (Rails'
  `sanitize` alone kept the text), and the footer is still sanitised for attributes.
- Help menu: hiding the menu no longer wipes the stored help labels and addresses.
- Custom CSS: `</` can no longer close the style block.
- Administration → Information: the menu item is skipped while the menu is rendered
  instead of being hidden with CSS.
- The custom welcome title is rendered by the server instead of being injected into
  the login form by JavaScript.
- All texts are translated (English, German); the settings page is one valid form
  again.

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

