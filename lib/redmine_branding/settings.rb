# frozen_string_literal: true

module RedmineBranding
  # Zugriff auf Setting.plugin_redmine_branding: Beschreibungen der Dateien
  # und alle Optionen der Einstellungsseite.
  module Settings
    # Schalter, die nur '1' oder '0' kennen
    BOOLEAN_KEYS = %w[
      login_logo login_background_enabled login_content_overlay show_version_footer override_footer
      hide_admin_info rebrand_help_menu hide_help_menu show_in_admin_menu ui_theme_enabled ui_admin_top_nav
      help_guide_enabled help_macros_enabled help_changelog_enabled help_security_enabled
      pwa_enabled mail_branding_enabled banner_enabled custom_css_allow_external
    ].freeze

    # Freitext
    TEXT_KEYS = %w[
      whitelabel_app_name custom_login_title custom_login_content custom_footer custom_css
      logo_link_url theme_color theme_color_dark banner_text
      ui_topbar_color ui_header_color ui_subnav_color ui_accent_color ui_surface_color
      ui_sidebar_color ui_card_color ui_text_color
      logo_position logo_type logo_text logo_text_color logo_first_letter_color
      help_custom_guide_label help_custom_guide_url
      help_macros_label help_macros_url
      help_changelog_label help_changelog_url
      help_security_label help_security_url
    ].freeze

    # Wahl aus einer festen Liste; alles andere fällt auf den Standard zurück
    CHOICE_KEYS = {
      'logo_position' => [%w[left center], 'left'],
      'logo_type' => [%w[image text], 'image'],
      'logo_link' => [%w[home my_page projects custom], 'my_page'],
      'logo_link_target' => [%w[self blank], 'self'],
      'banner_level' => [%w[info warning danger], 'info'],
      'login_background_fit' => [%w[cover contain center repeat], 'cover'],
      'login_layout' => [%w[default split], 'default'],
      'login_logo_position' => [%w[above_form in_panel left center right], 'above_form']
    }.freeze

    # Ganze Zahl: Grenzen und Standardwert
    INTEGER_KEYS = {
      'logo_max_height' => [[8, 200], 32],
      'logo_max_width' => [[8, 600], 160],
      'login_logo_max_height' => [[8, 400], 80],
      'login_logo_max_width' => [[8, 800], 240]
    }.freeze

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

    # Ganze Zahl innerhalb der Grenzen, sonst der Standardwert
    def integer(key)
      bounds, fallback = INTEGER_KEYS.fetch(key)
      value = read[key].to_s
      return fallback unless value.match?(%r{\A\d{1,4}\z})

      value.to_i.clamp(bounds[0], bounds[1])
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

    def pwa_enabled?
      enabled?('pwa_enabled')
    end

    def mail_branding?
      enabled?('mail_branding_enabled')
    end

    def banner?
      enabled?('banner_enabled') && text('banner_text').present?
    end

    def allow_external_css?
      enabled?('custom_css_allow_external')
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

    def theme_color
      text('theme_color')
    end

    # Öffnet das Logo in einem neuen Tab?
    def logo_link_new_tab?
      read['logo_link_target'].to_s == 'blank'
    end

    # Wahl aus CHOICE_KEYS, alles Unbekannte wird der Standard
    def choice(key)
      allowed, fallback = CHOICE_KEYS.fetch(key)
      value = read[key].to_s
      allowed.include?(value) ? value : fallback
    end

    def logo_position
      choice('logo_position')
    end

    def logo_type
      choice('logo_type')
    end

    # Eigener Text des Text-Logos; leer = Name der Anwendung
    def logo_text
      text('logo_text')
    end

    def logo_text_color
      text('logo_text_color')
    end

    def logo_first_letter_color
      text('logo_first_letter_color')
    end

    def theme_color_dark
      text('theme_color_dark')
    end

    # Größe des Logos im Kopf und auf der Anmeldeseite (CSS-Variablen)
    def logo_box
      { height: integer('logo_max_height'), width: integer('logo_max_width') }
    end

    def login_logo_box
      { height: integer('login_logo_max_height'), width: integer('login_logo_max_width') }
    end
  end
end
