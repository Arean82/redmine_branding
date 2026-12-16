# Redmine plugin directory – Branding

Fields for the entry on https://www.redmine.org/plugins (*Register a new plugin*).
Text fields use Redmine's Textile formatting.

## Plugin Name

Branding

## Identifier

redmine_branding

## Description

Logo and favicon for Redmine – managed under *Administration → Branding*, without server access and independent of the selected theme.

* Logo in the header before the page title (on mobile before the project selector), with a configurable pixel box that scales large images down, a text-logo fallback, and a left or centered position.
* Optional dark-mode logo (shown with a dark colour scheme or a dark-mode plugin).
* Logo link: home, my page, projects or a custom address – as a default and, if users like, per user; optionally in a new tab.
* Login page: logo (can be switched off), custom welcome title and background image.
* Favicon that replaces the theme's; sanitised SVG uploads.
* White-label app name in page titles, header, feeds and mail subjects, applied on the server.
* Logo in the header of notification mails.
* Notice bar above the header, in three styles.
* Custom footer (filtered HTML), optional Redmine version, hiding *Administration → Information*.
* Help (?) menu: label, target and visibility set on the server.
* Custom CSS with external references blocked by default; web-app manifest with theme colour.
* Export and import of all settings and images as JSON; change log on the settings page.
* Permission `manage_branding`, so branding can be delegated without full admin rights.
* JSON API: public descriptor of name, colours and logo URLs, plus authenticated export and import over HTTP.
* RTL-ready layout; English, German, French, Spanish, Portuguese (Brazil), Russian, Chinese and Japanese.

Tested with Redmine's themes Default, Alternate and Classic, and with the "Klar theme":https://github.com/stbt-de/redmine-klar-theme. English, German, French, Spanish, Portuguese (Brazil), Russian, Chinese and Japanese.

## Homepage

https://github.com/stbt-de/redmine-branding

## Code repository

https://github.com/stbt-de/redmine-branding

## Thumbnail

`docs/thumbnail.png` (100 × 100 px; source: `docs/thumbnail.svg`)

## Installation notes

The folder in @plugins/@ must be named <code>redmine_branding</code>.

<pre>
cd /path/to/redmine/plugins
git clone https://github.com/stbt-de/redmine-branding.git redmine_branding
</pre>

Or unpack the release zip from "GitHub releases":https://github.com/stbt-de/redmine-branding/releases into @plugins/@.

Restart Redmine. No database migration is needed. Then upload logo and favicon under *Administration → Branding*. The settings need the permission `manage_branding` (administrators always have it).

## Plugin version

1.3.1

## Redmine compatibility

Tick: **7.0.x**, **6.1.x**, **6.0.x** (tested; see README → *Tested with*).
Not 7.1.x until it has been tested.

## Updating this entry

On a new release: on redmine.org open the plugin → *Add a version*, enter the version
and the compatible Redmine versions. Change name, description or installation notes
here first, then copy them over.
