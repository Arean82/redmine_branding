# frozen_string_literal: true

module RedmineBranding
  # Kopf jeder Seite:
  #   <meta name="branding-logo-link" content="/my/page" data-label="Meine Seite">
  #     immer – Ziel des Logos (auch für die Fallback-Kachel eines Themes)
  #   <meta name="branding-logo" content="/branding/logo?v=…">
  #     nur wenn ein Logo hochgeladen ist
  # Themes, die das Logo selbst darstellen, setzen data-branding-logo="theme"
  # an <html>; dann fügt branding.js nichts ein und das Theme liest die
  # Meta-Tags.
  #
  # Anmeldeseite: Hintergrundbild, Logo (hell/dunkel) und eigener
  # Begrüßungstitel über dem Formular.
  # Hinweisbalken: vor dem Kopf, abschaltbar.
  class Hooks < Redmine::Hook::ViewListener
    def view_layouts_base_html_head(context = {})
      controller = context[:controller]
      url, label = LogoLink.target_for(User.current, controller)
      tags = [tag.meta(name: 'branding-logo-link', content: url, data: { label: label })]
      tags << tag.meta(name: 'branding-logo-link-target', content: Settings.logo_link_new_tab? ? '_blank' : '_self')

      theme_color = Settings.theme_color
      tags << tag.meta(name: 'theme-color', content: theme_color) if theme_color.present?

      logo = Asset.new('logo').current
      dark_logo = Asset.new('logo_dark').current
      if logo
        tags << tag.meta(name: 'branding-logo', content: asset_url(controller, 'logo', logo))
        tags << tag.meta(name: 'branding-logo-dark', content: asset_url(controller, 'logo_dark', dark_logo)) if dark_logo
        tags << apple_touch_icon_tag(controller, logo)
      end
      tags << manifest_link_tag(controller) if Settings.pwa_enabled? && (logo || Asset.new('favicon').current)

      if logo || Settings.custom_login_title.present? || Settings.banner?
        tags << stylesheet_link_tag('branding', plugin: 'redmine_branding')
      end
      if logo
        tags << tag.style(logo_size_css)
        tags << javascript_include_tag('branding', plugin: 'redmine_branding', defer: true)
      end

      safe_join(tags.compact, "\n")
    end

    # Hinweisbalken vor dem Kopf
    def view_layouts_base_body_top(_context = {})
      return '' unless Settings.banner?

      level = Settings.read['banner_level'].to_s
      level = 'info' unless %w[info warning danger].include?(level)
      tag.div(class: "branding-banner branding-banner-#{level}", role: 'status') do
        sanitize(RedmineBranding::Sanitizer.html(Settings.text('banner_text')))
      end
    end

    def view_account_login_top(context = {})
      parts = []
      parts << login_background(context[:controller])
      parts << login_logo(context[:controller])
      title = Settings.custom_login_title
      parts << tag.h2(title, class: 'branding-login-title') if title.present?
      safe_join(parts.compact, "\n")
    end

    render_on :view_my_account_preferences, partial: 'branding/user_preference'
    render_on :view_users_form_preferences, partial: 'branding/user_preference'
    render_on :view_layouts_base_body_bottom, partial: 'branding/version_footer'

    private

    def asset_url(controller, kind, meta)
      controller.branding_asset_path(kind, v: meta['digest'])
    end

    def login_background(controller)
      return '' unless Settings.enabled?('login_background_enabled')

      meta = Asset.new('login_background').current
      return '' unless meta

      tag.div(class: 'branding-login-background',
              style: "background-image: url('#{asset_url(controller, 'login_background', meta)}')")
    end

    def login_logo(controller)
      return '' unless Settings.login_logo?

      logo = Asset.new('logo').current
      return '' unless logo

      dark = Asset.new('logo_dark').current
      tag.div(class: 'branding-login-logo') do
        logo_picture(asset_url(controller, 'logo', logo), dark && asset_url(controller, 'logo_dark', dark),
                     alt: Setting.app_title)
      end
    end

    # Hell/Dunkel ohne Skript: <picture> mit prefers-color-scheme
    def logo_picture(light_url, dark_url, alt:)
      image = tag.img(src: light_url, alt: alt)
      return image unless dark_url

      source = tag.source(srcset: dark_url, media: '(prefers-color-scheme: dark)')
      tag.picture(safe_join([source, image]))
    end

    # Größe kommt aus den Einstellungen; das Bild passt sich innerhalb des
    # Rahmens an, wird also nie verzerrt und nie über den Rahmen hinaus groß.
    def logo_size_css
      box = Settings.logo_box
      login = Settings.login_logo_box
      <<~CSS
        :root {
          --branding-logo-max-height: #{box[:height]}px;
          --branding-logo-max-width: #{box[:width]}px;
          --branding-login-logo-max-height: #{login[:height]}px;
          --branding-login-logo-max-width: #{login[:width]}px;
        }
      CSS
    end

    def apple_touch_icon_tag(controller, logo)
      tag.link(rel: 'apple-touch-icon', href: asset_url(controller, 'logo', logo))
    end

    def manifest_link_tag(controller)
      tag.link(rel: 'manifest', href: controller.branding_manifest_path)
    end
  end
end
