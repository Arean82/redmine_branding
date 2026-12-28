# frozen_string_literal: true

# Branding – Logo, Favicon und White-Label für Redmine, unabhängig vom Theme
#
#   Logo im Kopf      vor dem Seitentitel; Linkziel als Vorgabe des Admins,
#                     auf Wunsch je Benutzer (Mein Konto)
#   Anmeldeseite      Logo, Hintergrundbild und eigener Begrüßungstitel
#   Favicon           ersetzt das Favicon des Themes
#   White-Label       eigener App-Name, Fuß, Hinweisbalken, eigene CSS
#   Hilfe-Menü        Beschriftung, Ziel und Sichtbarkeit des (?) Eintrags
#
# Einstellungen unter Administration → Branding.

Redmine::AccessControl.map do |map|
  map.permission :manage_branding,
                 { branding_settings: %i[show upload remove update_options export import] },
                 require: :loggedin
end

Redmine::Plugin.register :redmine_branding do
  name 'Branding'
  author 'stbt.de'
  author_url 'https://stbt.de/'
  description 'Logo im Kopf, Logo auf der Anmeldeseite und Favicon – für jedes Theme.'
  version '1.3.3'
  url 'https://github.com/stbt-de/redmine-branding'
  requires_redmine version_or_higher: '6.0.0'

  # Gespeichert wird über Setting.plugin_redmine_branding. Bewusst ohne
  # :partial – Redmines generisches Einstellungsformular würde beim Speichern
  # den ganzen Hash ersetzen und hochgeladene Dateien verwerfen. Die
  # Einstellungen haben deshalb eine eigene Seite in der Administration.
  settings partial: 'branding/redirect_to_settings', default: {
    'logo' => nil, 'logo_dark' => nil, 'favicon' => nil, 'login_background' => nil,
    'login_logo' => '1', 'login_background_enabled' => '0',
    'login_background_fit' => 'cover',
    'login_layout' => 'default',
    'login_logo_position' => 'above_form',
    'login_content_overlay' => '1',
    'custom_login_content' => '',
    'logo_link' => 'my_page', 'logo_link_url' => '', 'logo_link_target' => 'self',
    'logo_position' => 'left',
    'logo_type' => 'image', 'logo_text' => '',
    'logo_text_color' => '', 'logo_first_letter_color' => '',
    'logo_max_height' => '32', 'logo_max_width' => '160',
    'login_logo_max_height' => '80', 'login_logo_max_width' => '240',
    'show_version_footer' => '1',
    'override_footer' => '0',
    'custom_footer' => '',
    'hide_admin_info' => '0',
    'show_in_admin_menu' => '0',
    'whitelabel_app_name' => '',
    'custom_login_title' => '',
    'custom_css' => '',
    'custom_css_allow_external' => '0',
    'theme_color' => '',
    'theme_color_dark' => '',
    'ui_theme_enabled' => '0',
    'ui_admin_top_nav' => '0',
    'ui_topbar_color' => '#1e3a5f',
    'ui_header_color' => '#f1f5f9',
    'ui_subnav_color' => '#264568',
    'ui_accent_color' => '#f97316',
    'ui_surface_color' => '#f8fafc',
    'ui_sidebar_color' => '#f6f6fa',
    'ui_card_color' => '#ffffff',
    'ui_text_color' => '#181c25',
    'pwa_enabled' => '1',
    'mail_branding_enabled' => '0',
    'banner_enabled' => '0',
    'banner_text' => '',
    'banner_level' => 'info',
    'rebrand_help_menu' => '0',
    'hide_help_menu' => '0',
    'help_guide_enabled' => '0',
    'help_custom_guide_label' => 'User Guide',
    'help_custom_guide_url' => '',
    'help_macros_enabled' => '0',
    'help_macros_label' => 'Wiki Macros',
    'help_macros_url' => '',
    'help_changelog_enabled' => '0',
    'help_changelog_label' => 'Changelog',
    'help_changelog_url' => '',
    'help_security_enabled' => '0',
    'help_security_label' => 'Security Advisories',
    'help_security_url' => ''
  }

  menu :admin_menu, :redmine_branding,
       { controller: 'branding_settings', action: 'show' },
       caption: :label_branding,
       icon: 'photo',
       html: { class: 'icon icon-photo' },
       if: Proc.new {
         RedmineBranding::Settings.enabled?('show_in_admin_menu') &&
           User.current.allowed_to?({ controller: 'branding_settings', action: 'show' }, nil, global: true)
       }
end

module RedmineBrandingSettingsControllerPatch
  def plugin
    if params[:id] == 'redmine_branding' && request.get?
      @assets = RedmineBranding::Asset::UI_KINDS.map { |kind| RedmineBranding::Asset.new(kind) }
      @audit = RedmineBranding::Audit.recent(10)
      render template: 'branding_settings/show'
    else
      super
    end
  end
end

SettingsController.prepend(RedmineBrandingSettingsControllerPatch) unless
  SettingsController.ancestors.include?(RedmineBrandingSettingsControllerPatch)

# Hook-Klasse laden, damit sie sich bei Redmine registriert (Zeitwerk lädt
# lib/ nur bei Bedarf), das Favicon für alle Seiten umstellen, die
# Benutzereinstellung "Logo verlinkt auf" ergänzen und die serverseitigen
# Korrekturen anbringen: eigener App-Name, Mail-Kopf und ausgeblendeter
# Menüpunkt "Information".
RedmineBranding::Hooks
ApplicationHelper.prepend(RedmineBranding::FaviconHelper) unless ApplicationHelper < RedmineBranding::FaviconHelper
UserPreference.include(RedmineBranding::UserPreferencePatch) unless UserPreference < RedmineBranding::UserPreferencePatch
Setting.singleton_class.prepend(RedmineBranding::Whitelabel::SettingPatch) unless
  Setting.singleton_class.ancestors.include?(RedmineBranding::Whitelabel::SettingPatch)
Setting.singleton_class.prepend(RedmineBranding::MailBranding::SettingPatch) unless
  Setting.singleton_class.ancestors.include?(RedmineBranding::MailBranding::SettingPatch)
Redmine::MenuManager::MenuHelper.prepend(RedmineBranding::MenuPatch) unless
  Redmine::MenuManager::MenuHelper.ancestors.include?(RedmineBranding::MenuPatch)
Redmine::MenuManager::MenuItem.prepend(RedmineBranding::HelpMenuPatch::MenuItemPatch) unless
  Redmine::MenuManager::MenuItem.ancestors.include?(RedmineBranding::HelpMenuPatch::MenuItemPatch)
