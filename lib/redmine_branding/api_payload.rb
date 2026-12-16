# frozen_string_literal: true

module RedmineBranding
  # Antwort von GET /branding.json: die Daten, die ohnehin in jeder Seite im
  # <head> stehen (Name, Farben, Logo-Adressen) als JSON.
  module ApiPayload
    module_function

    def build(controller)
      {
        'app_name' => Setting.app_title.to_s,
        'theme_color' => presence(Settings.theme_color),
        'theme_color_dark' => presence(Settings.theme_color_dark),
        'logo_type' => TextLogo.active? ? 'text' : 'image',
        'logo_position' => Settings.logo_position,
        'logo_text' => TextLogo.active? ? TextLogo.text : nil,
        'logo_text_color' => presence(TextLogo.text_color),
        'logo_first_letter_color' => presence(TextLogo.first_letter_color),
        'logo_link' => Settings.choice('logo_link'),
        'logo_link_target' => Settings.choice('logo_link_target'),
        'logo' => asset_entry(controller, 'logo'),
        'logo_dark' => asset_entry(controller, 'logo_dark'),
        'favicon' => asset_entry(controller, 'favicon'),
        'login_background' => asset_entry(controller, 'login_background'),
        'manifest_url' => Settings.pwa_enabled? ? controller.branding_manifest_path : nil
      }
    end

    def asset_entry(controller, kind)
      asset = Asset.new(kind)
      meta = asset.current
      return nil unless meta

      {
        'url' => controller.branding_asset_path(kind, v: meta['digest']),
        'content_type' => meta['content_type'],
        'digest' => meta['digest'],
        'bytes' => File.size(asset.path(meta))
      }
    end

    def presence(value)
      value.present? ? value : nil
    end
  end
end
