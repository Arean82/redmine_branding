# frozen_string_literal: true

# Administration → Branding
class BrandingSettingsController < ApplicationController
  layout 'admin'
  self.main_menu = false
  menu_item :redmine_branding

  before_action :require_admin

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
    link = params[:logo_link].to_s
    link = RedmineBranding::LogoLink::DEFAULT unless RedmineBranding::LogoLink::CHOICES.include?(link)
    url = params[:logo_link_url].to_s.strip

    if link == 'custom' && !RedmineBranding::LogoLink.valid_url?(url)
      flash[:error] = l(:error_branding_logo_link_url)
    else
      RedmineBranding::Settings.write(
        'login_logo' => params[:login_logo] == '1' ? '1' : '0',
        'logo_link' => link,
        'logo_link_url' => url,
        'show_version_footer' => params[:show_version_footer] == '1' ? '1' : '0',
        'override_footer' => params[:override_footer] == '1' ? '1' : '0',
        'custom_footer' => params[:custom_footer].to_s,
        'hide_admin_info' => params[:hide_admin_info] == '1' ? '1' : '0',
        'whitelabel_app_name' => params[:whitelabel_app_name].to_s.strip,
        'rebrand_help_menu' => params[:rebrand_help_menu] == '1' ? '1' : '0',
        'hide_help_menu' => params[:hide_help_menu] == '1' ? '1' : '0',
        'help_guide_enabled' => params[:help_guide_enabled] == '1' ? '1' : '0',
        'help_custom_guide_label' => params[:help_custom_guide_label].to_s.strip,
        'help_custom_guide_url' => params[:help_custom_guide_url].to_s.strip,
        'help_macros_enabled' => params[:help_macros_enabled] == '1' ? '1' : '0',
        'help_macros_label' => params[:help_macros_label].to_s.strip,
        'help_macros_url' => params[:help_macros_url].to_s.strip,
        'help_changelog_enabled' => params[:help_changelog_enabled] == '1' ? '1' : '0',
        'help_changelog_label' => params[:help_changelog_label].to_s.strip,
        'help_changelog_url' => params[:help_changelog_url].to_s.strip,
        'help_security_enabled' => params[:help_security_enabled] == '1' ? '1' : '0',
        'help_security_label' => params[:help_security_label].to_s.strip,
        'help_security_url' => params[:help_security_url].to_s.strip,
        'custom_login_title' => params[:custom_login_title].to_s.strip,
        'custom_css' => params[:custom_css].to_s
      )
      flash[:notice] = l(:notice_successful_update)
    end
    redirect_to branding_settings_path
  end

  private

  def max_size_label(kind)
    ActiveSupport::NumberHelper.number_to_human_size(RedmineBranding::Asset.new(kind).max_size, locale: current_language)
  end
end
