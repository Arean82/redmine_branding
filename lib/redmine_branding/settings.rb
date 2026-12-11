# frozen_string_literal: true

module RedmineBranding
  # Zugriff auf Setting.plugin_redmine_branding: Beschreibungen der Dateien
  # ('logo', 'favicon') und alle Optionen der Einstellungsseite.
  module Settings
    module_function

    def read
      value = Setting.plugin_redmine_branding
      value.is_a?(Hash) ? value.to_h.stringify_keys : {}
    end

    def write(values)
      Setting.plugin_redmine_branding = read.merge(values.stringify_keys)
    end

    # Schalter: '1' = an. Alles andere – auch nil aus einer älteren
    # gespeicherten Fassung ohne den Schlüssel – bedeutet aus.
    def enabled?(key)
      read[key].to_s == '1'
    end

    def text(key)
      read[key].to_s.strip
    end

    def login_logo?
      read['login_logo'].to_s != '0'
    end

    # Standard ist an (init.rb); aus nur bei ausdrücklichem '0'
    def show_version_footer?
      read['show_version_footer'].to_s != '0'
    end

    def override_footer?
      enabled?('override_footer')
    end

    def hide_admin_info?
      enabled?('hide_admin_info')
    end

    def rebrand_help_menu?
      enabled?('rebrand_help_menu')
    end

    def hide_help_menu?
      enabled?('hide_help_menu')
    end

    def whitelabel_app_name
      text('whitelabel_app_name')
    end

    def custom_footer
      text('custom_footer')
    end

    def custom_css
      text('custom_css')
    end

    def custom_login_title
      text('custom_login_title')
    end
  end
end
