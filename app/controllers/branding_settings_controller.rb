# frozen_string_literal: true

# Administration → Branding
class BrandingSettingsController < ApplicationController
  layout 'admin'
  self.main_menu = false
  menu_item :redmine_branding

  before_action :require_admin

  # Schalter der Einstellungsseite; alles außer '1' wird als aus gespeichert
  BOOLEAN_OPTIONS = %w[
    login_logo show_version_footer override_footer hide_admin_info
    rebrand_help_menu hide_help_menu
    help_guide_enabled help_macros_enabled help_changelog_enabled help_security_enabled
  ].freeze

  # Freitext; wird beim Speichern von Leerraum befreit
  TEXT_OPTIONS = %w[
    whitelabel_app_name custom_login_title custom_footer custom_css
    help_custom_guide_label help_custom_guide_url
    help_macros_label help_macros_url
    help_changelog_label help_changelog_url
    help_security_label help_security_url
  ].freeze

  # Adressen im Hilfe-Menü – geprüft wie die Adresse des Logos
  URL_OPTIONS = %w[
    help_custom_guide_url help_macros_url help_changelog_url help_security_url
  ].freeze

  # Für die Fehlermeldung: welches Feld ist gemeint
  URL_OPTION_LABELS = URL_OPTIONS.to_h { |key| [key, RedmineBranding::HelpMenu.title_for_url_key(key)] }.freeze

  def show
    @logo = RedmineBranding::Asset.new('logo')
    @favicon = RedmineBranding::Asset.new('favicon')
  end

  def upload
    kind = params[:kind]
    begin
      RedmineBranding::Asset.new(kind).store!(params[:file])
      flash[:notice] = l(:"notice_branding_#{kind}_saved")
    rescue RedmineBranding::Asset::InvalidUpload => e
      flash[:error] = l(:"error_branding_#{e.reason}", size: max_size_label(kind))
    end
    redirect_to branding_settings_path
  end

  def remove
    kind = params[:kind]
    RedmineBranding::Asset.new(kind).remove!
    flash[:notice] = l(:"notice_branding_#{kind}_removed")
    redirect_to branding_settings_path
  end

  def update_options
    values = option_values
    error = option_error(values)

    if error
      flash[:error] = error
    else
      RedmineBranding::Settings.write(values)
      flash[:notice] = l(:notice_successful_update)
    end
    redirect_to branding_settings_path
  end

  private

  def option_values
    values = {}
    BOOLEAN_OPTIONS.each { |key| values[key] = params[key].to_s == '1' ? '1' : '0' }
    # Freitext nur übernehmen, wenn er mitgeschickt wurde: ein Feld, das die
    # Seite nicht enthält, darf den gespeicherten Wert nicht löschen.
    TEXT_OPTIONS.each { |key| values[key] = params[key].to_s.strip if params.key?(key) }
    values['logo_link'] = logo_link_choice(params[:logo_link])
    values['logo_link_url'] = params[:logo_link_url].to_s.strip
    values
  end

  def logo_link_choice(value)
    choice = value.to_s
    RedmineBranding::LogoLink::CHOICES.include?(choice) ? choice : RedmineBranding::LogoLink::DEFAULT
  end

  # Gültig sind relative Adressen (/…) und http(s); dieselbe Prüfung wie beim
  # Logo-Ziel. Ungültige Adressen werden nicht gespeichert.
  def option_error(values)
    if values['logo_link'] == 'custom' && !RedmineBranding::LogoLink.valid_url?(values['logo_link_url'])
      l(:error_branding_logo_link_url)
    elsif (key = URL_OPTIONS.find { |option| values[option].present? && !RedmineBranding::LogoLink.valid_url?(values[option]) })
      l(:error_branding_help_url, field: l(URL_OPTION_LABELS[key]))
    end
  end

  def max_size_label(kind)
    ActiveSupport::NumberHelper.number_to_human_size(RedmineBranding::Asset.new(kind).max_size, locale: current_language)
  end
end
