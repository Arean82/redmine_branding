## 1.3.1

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
