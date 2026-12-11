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

