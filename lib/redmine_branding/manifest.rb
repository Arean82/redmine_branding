# frozen_string_literal: true

module RedmineBranding
  # Inhalt von /branding/manifest (Web-App-Manifest).
  #
  # Ohne Symbol lässt sich die Anwendung nicht auf dem Startbildschirm
  # ablegen; dann wird das Manifest gar nicht erst verlinkt.
  module Manifest
    module_function

    def payload
      {
        'name' => Setting.app_title.to_s,
        'short_name' => Setting.app_title.to_s[0, 12],
        'start_url' => '/',
        'scope' => '/',
        'display' => 'standalone',
        'background_color' => '#ffffff',
        'theme_color' => Settings.theme_color.presence || '#ffffff',
        'icons' => icons
      }
    end

    def icons
      entries = []
      entries << icon('logo') if Asset.new('logo').current
      entries << icon('favicon') if Asset.new('favicon').current
      entries.compact
    end

    def icon(kind)
      meta = Asset.new(kind).current
      return nil unless meta

      {
        'src' => "/branding/#{kind}?v=#{meta['digest']}",
        'type' => meta['content_type'],
        'sizes' => 'any',
        'purpose' => 'any'
      }
    end
  end
end
