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
      tags << tag.meta(name: 'branding-logo-position', content: Settings.logo_position)

      tags.concat(theme_color_tags)
      tags.concat(logo_tags(controller))

      logo = Asset.new('logo').current
      text_logo = TextLogo.active?
      tags << manifest_link_tag(controller) if Settings.pwa_enabled? && (logo || Asset.new('favicon').current)

      if logo || text_logo || Settings.custom_login_title.present? || Settings.banner?
        tags << stylesheet_link_tag('branding', plugin: 'redmine_branding')
      end
      if logo || text_logo
        tags << tag.style(logo_size_css)
        tags << javascript_include_tag('branding', plugin: 'redmine_branding', defer: true)
      elsif Settings.theme_color_dark.present? || Settings.theme_color.present?
        tags << javascript_include_tag('branding', plugin: 'redmine_branding', defer: true)
      end

      safe_join(tags.compact, "\n")
    end

    # Browserleiste: hell (ohne media) und dunkel (prefers-color-scheme).
    # Für den Dunkelmodus-Schalter einer Erweiterung trägt das helle Meta die
    # Werte als data-Attribute, branding.js tauscht sie beim Umschalten.
    def theme_color_tags
      light = Settings.theme_color
      dark = Settings.theme_color_dark
      return [] if light.blank? && dark.blank?

      tags = []
      if light.present?
        data = dark.present? ? { branding_dark: dark } : {}
        tags << tag.meta(name: 'theme-color', content: light, data: data)
      end
      tags << tag.meta(name: 'theme-color', content: dark, media: '(prefers-color-scheme: dark)') if dark.present?
      tags
    end

    def logo_tags(controller)
      tags = []
      logo = Asset.new('logo').current
      if logo && !TextLogo.active?
        dark_logo = Asset.new('logo_dark').current
        tags << tag.meta(name: 'branding-logo', content: asset_url(controller, 'logo', logo))
        tags << tag.meta(name: 'branding-logo-dark', content: asset_url(controller, 'logo_dark', dark_logo)) if dark_logo
        tags << apple_touch_icon_tag(controller, logo)
      end

      if TextLogo.active?
        tags << tag.meta(name: 'branding-logo-text', content: TextLogo.text)
        tags << tag.meta(name: 'branding-logo-text-color', content: TextLogo.text_color) if TextLogo.text_color.present?
        tags << tag.meta(name: 'branding-logo-first-letter-color', content: TextLogo.first_letter_color) if TextLogo.first_letter_color.present?
      end
      tags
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

      layout = Settings.read['login_layout'].to_s
      layout = 'default' unless %w[default split].include?(layout)
      logo_pos = Settings.read['login_logo_position'].to_s
      logo_pos = 'above_form' unless %w[above_form in_panel left center right].include?(logo_pos)
      title = Settings.custom_login_title
      content = Settings.text('custom_login_content')
      logo_html = login_logo(context[:controller], logo_pos)

      if layout == 'split' || content.present?
        panel_parts = []
        panel_parts << logo_html if logo_pos == 'in_panel' && logo_html.present?
        panel_parts << tag.h2(title, class: 'branding-login-title') if title.present?
        if content.present?
          panel_parts << tag.div(sanitize(RedmineBranding::Sanitizer.html(content)),
                                 class: 'branding-login-content')
        end
        overlay_class = Settings.enabled?('login_content_overlay') ? ' branding-login-panel-overlay' : ''
        parts << tag.div(safe_join(panel_parts.compact, "\n"),
                         class: "branding-login-panel branding-login-layout-#{layout}#{overlay_class}")
        parts << logo_html if logo_pos != 'in_panel' && logo_html.present?
      else
        parts << logo_html if logo_html.present?
        parts << tag.h2(title, class: 'branding-login-title') if title.present?
      end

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

      fit = Settings.read['login_background_fit'].to_s
      fit = 'cover' unless %w[cover contain center repeat].include?(fit)
      tag.div(class: "branding-login-background branding-login-bg-#{fit}",
              style: "background-image: url('#{asset_url(controller, 'login_background', meta)}')")
    end

    def login_logo(controller, position = 'above_form')
      return '' unless Settings.login_logo?

      css_class = "branding-login-logo branding-login-logo-#{position}"
      if TextLogo.active?
        tag.div(class: css_class) { text_logo_markup }
      else
        logo = Asset.new('logo').current
        return '' unless logo

        dark = Asset.new('logo_dark').current
        tag.div(class: css_class) do
          logo_images(asset_url(controller, 'logo', logo),
                      dark && asset_url(controller, 'logo_dark', dark),
                      alt: Setting.app_title)
        end
      end
    end

    # Hell und dunkel als zwei Bilder; welches sichtbar ist, entscheidet das
    # Stylesheet (prefers-color-scheme und html.dark-mode).
    def logo_images(light_url, dark_url, alt:)
      safe_join([
                  tag.img(src: light_url, alt: alt, class: 'branding-logo-img branding-logo-img-light'),
                  (tag.img(src: dark_url, alt: alt, class: 'branding-logo-img branding-logo-img-dark') if dark_url)
                ].compact, "\n")
    end

    def text_logo_markup
      style = TextLogo.text_color.present? ? "color: #{TextLogo.text_color}" : nil
      first_style = TextLogo.first_letter_color.present? ? "color: #{TextLogo.first_letter_color}" : nil
      tag.span(class: 'branding-logo-text', style: style) do
        safe_join([
                    tag.span(TextLogo.first_letter, class: 'branding-logo-first-letter', style: first_style),
                    tag.span(TextLogo.rest, class: 'branding-logo-rest')
                  ])
      end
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
