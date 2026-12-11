# frozen_string_literal: true

require 'base64'
require 'json'

module RedmineBranding
  # Export und Import der Branding-Einstellungen samt Bildern.
  #
  # Gedacht für mehrere Installationen derselben Organisation: einmal
  # einrichten, als JSON sichern, anderswo einlesen.
  module Portable
    FORMAT = 1
    LINK_TARGETS = %w[self blank].freeze
    BANNER_LEVELS = %w[info warning danger].freeze

    module_function

    def export
      {
        'format' => FORMAT,
        'plugin_version' => Redmine::Plugin.find(:redmine_branding).version,
        'settings' => exportable_settings,
        'assets' => exported_assets
      }
    end

    def exportable_settings
      Settings.read.reject { |key, _value| Asset::KINDS.key?(key) }
    end

    def exported_assets
      Asset::KINDS.keys.each_with_object({}) do |kind, memo|
        asset = Asset.new(kind)
        meta = asset.current
        next unless meta

        memo[kind] = {
          'content_type' => meta['content_type'],
          'digest' => meta['digest'],
          'content' => Base64.strict_encode64(File.binread(asset.path(meta)))
        }
      end
    end

    # Liefert { settings: <Anzahl>, assets: <Anzahl>, errors: [...] }
    def import(payload)
      data = payload.is_a?(Hash) ? payload : JSON.parse(payload.to_s)
      unless data.is_a?(Hash) && data['format'].to_i == FORMAT
        raise ArgumentError, 'unsupported format'
      end

      settings = sanitized_settings(data['settings'])
      Settings.write(settings) if settings.any?

      result = { settings: settings.size, assets: 0, errors: [] }
      restore_assets(data['assets'], result)
      result
    end

    # Nur bekannte Schlüssel, Werte in der Form der Einstellungsseite
    def sanitized_settings(values)
      values = {} unless values.is_a?(Hash)
      result = {}

      Settings::BOOLEAN_KEYS.each { |key| result[key] = values[key].to_s == '1' ? '1' : '0' if values.key?(key) }
      Settings::TEXT_KEYS.each { |key| result[key] = values[key].to_s.strip if values.key?(key) }
      Settings::INTEGER_KEYS.each_key { |key| result[key] = values[key].to_s if values.key?(key) }

      if values.key?('logo_link')
        choice = values['logo_link'].to_s
        result['logo_link'] = LogoLink::CHOICES.include?(choice) ? choice : LogoLink::DEFAULT
      end
      if values.key?('logo_link_target')
        target = values['logo_link_target'].to_s
        result['logo_link_target'] = LINK_TARGETS.include?(target) ? target : 'self'
      end
      if values.key?('banner_level')
        level = values['banner_level'].to_s
        result['banner_level'] = BANNER_LEVELS.include?(level) ? level : 'info'
      end

      result
    end

    def restore_assets(assets, result)
      return unless assets.is_a?(Hash)

      assets.each do |kind, entry|
        next unless Asset::KINDS.key?(kind.to_s)
        next unless entry.is_a?(Hash) && entry['content_type'].present? && entry['content'].present?

        begin
          Asset.new(kind).restore!(entry['content_type'], Base64.strict_decode64(entry['content'].to_s))
          result[:assets] += 1
        rescue Asset::InvalidUpload, ArgumentError => e
          result[:errors] << "#{kind}: #{e.message}"
        end
      end
    end
  end
end
