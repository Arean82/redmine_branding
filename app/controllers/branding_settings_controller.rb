# frozen_string_literal: true

require 'json'

# Administration → Branding
class BrandingSettingsController < ApplicationController
  layout 'admin'
  self.main_menu = false
  menu_item :redmine_branding

  # Zugriff über die Berechtigung :manage_branding (Administratoren haben sie
  # immer, sie kann aber auch einer Rolle ohne Adminrechte gegeben werden).
  before_action :authorize_global

  INTEGER = /\A\d{1,4}\z/
  HEX_COLOR = /\A#\h{3}(\h{3})?\z/

  # Farbangaben, die als Hex-Wert gespeichert werden
  COLOR_OPTIONS = %w[
    theme_color theme_color_dark logo_text_color logo_first_letter_color
    ui_topbar_color ui_header_color ui_subnav_color ui_accent_color ui_surface_color
    ui_sidebar_color ui_card_color ui_text_color
  ].freeze

  # Adressen im Hilfe-Menü – geprüft wie die Adresse des Logos
  URL_OPTIONS = %w[
    help_custom_guide_url help_macros_url help_changelog_url help_security_url
  ].freeze

  URL_OPTION_LABELS = URL_OPTIONS.to_h { |key| [key, RedmineBranding::HelpMenu.title_for_url_key(key)] }.freeze

  def show
    @assets = RedmineBranding::Asset::UI_KINDS.map { |kind| RedmineBranding::Asset.new(kind) }
    @audit = RedmineBranding::Audit.recent(10)
  end

  def upload
    kind = known_kind or return head(:not_found)

    begin
      RedmineBranding::Asset.new(kind).store!(params[:file])
      RedmineBranding::Audit.record('upload', kind, details: params[:file].try(:original_filename))
      flash[:notice] = l(:"notice_branding_#{kind}_saved")
    rescue RedmineBranding::Asset::InvalidUpload => e
      flash[:error] = l(:"error_branding_#{e.reason}", size: max_size_label(kind))
    end
    redirect_to branding_return_path
  end

  def remove
    kind = known_kind or return head(:not_found)

    RedmineBranding::Asset.new(kind).remove!
    RedmineBranding::Audit.record('remove', kind)
    flash[:notice] = l(:"notice_branding_#{kind}_removed")
    redirect_to branding_return_path
  end

  def update_options
    values = option_values
    error = option_error(values)

    if error
      flash[:error] = error
    else
      RedmineBranding::Settings.write(values)
      RedmineBranding::Audit.record('update', 'options', details: values.keys.sort.join(', '))
      flash[:notice] = l(:notice_successful_update)
    end
    redirect_to branding_return_path
  end

  def export
    payload = JSON.pretty_generate(RedmineBranding::Portable.export)
    RedmineBranding::Audit.record('export', 'options')
    send_data payload,
              filename: "redmine-branding-#{Redmine::Plugin.find(:redmine_branding).version}.json",
              type: 'application/json'
  end

  def import
    upload = params[:file]
    if upload.blank?
      flash[:error] = l(:error_branding_import_blank)
      return redirect_to(branding_settings_path)
    end

    content = upload.respond_to?(:read) ? upload.read : upload.to_s
    result = RedmineBranding::Portable.import(content)
    RedmineBranding::Audit.record('import', 'options', details: "settings=#{result[:settings]} assets=#{result[:assets]}")
    flash[:notice] = l(:notice_branding_imported, settings: result[:settings], assets: result[:assets])
    flash[:warning] = l(:warning_branding_import_assets, errors: result[:errors].join('; ')) if result[:errors].any?
    redirect_to branding_settings_path
  rescue JSON::ParserError, ArgumentError
    flash[:error] = l(:error_branding_import_format)
    redirect_to branding_settings_path
  end

  private

  def known_kind
    kind = params[:kind].to_s
    RedmineBranding::Asset::KINDS.key?(kind) ? kind : nil
  end

  def branding_return_path
    if request.referer.to_s.include?('/settings/plugin/redmine_branding')
      plugin_settings_path('redmine_branding')
    else
      branding_settings_path
    end
  end

  def option_values
    values = {}
    RedmineBranding::Settings::BOOLEAN_KEYS.each do |key|
      values[key] = params[key].to_s == '1' ? '1' : '0'
    end
    # Freitext nur übernehmen, wenn er mitgeschickt wurde: ein Feld, das die
    # Seite nicht enthält, darf den gespeicherten Wert nicht löschen.
    RedmineBranding::Settings::TEXT_KEYS.each do |key|
      values[key] = params[key].to_s.strip if params.key?(key)
    end
    RedmineBranding::Settings::INTEGER_KEYS.each do |key, (bounds, fallback)|
      raw = params[key].to_s.strip
      values[key] = raw.match?(INTEGER) ? raw.to_i.clamp(bounds[0], bounds[1]).to_s : fallback.to_s
    end

    values['logo_link'] = logo_link_choice(params[:logo_link])
    values['logo_link_url'] = params[:logo_link_url].to_s.strip
    RedmineBranding::Settings::CHOICE_KEYS.each do |key, (allowed, fallback)|
      raw = params[key].to_s
      values[key] = allowed.include?(raw) ? raw : fallback
    end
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
    elsif (color = COLOR_OPTIONS.find { |option| values[option].present? && !values[option].match?(HEX_COLOR) })
      l(:error_branding_color, field: l(:"field_branding_#{color}"))
    elsif (key = URL_OPTIONS.find { |option| values[option].present? && !RedmineBranding::LogoLink.valid_url?(values[option]) })
      l(:error_branding_help_url, field: l(URL_OPTION_LABELS[key]))
    end
  end

  def max_size_label(kind)
    ActiveSupport::NumberHelper.number_to_human_size(RedmineBranding::Asset.new(kind).max_size, locale: current_language)
  end
end
