# frozen_string_literal: true

module RedmineBranding
  # Kopf jeder Seite:
  #   <meta name="branding-logo-link" content="/my/page" data-label="Meine Seite">
  #     immer – Ziel des Logos (auch für die Fallback-Kachel eines Themes)
  #   <meta name="branding-logo" content="/branding/logo?v=…">
  #     + branding.css / branding.js, nur wenn ein Logo hochgeladen ist
  # Themes, die das Logo selbst darstellen, setzen data-branding-logo="theme"
  # an <html>; dann fügt branding.js nichts ein und das Theme liest die
  # Meta-Tags.
  #
  # Anmeldeseite: Logo und eigener Begrüßungstitel über dem Formular
  # (Logo abschaltbar). Beides serverseitig – der Titel wurde bisher per
  # JavaScript in das fertige Formular geschoben.
  # Mein Konto / Benutzer bearbeiten: Einstellung "Logo verlinkt auf".
  class Hooks < Redmine::Hook::ViewListener
    def view_layouts_base_html_head(context = {})
      controller = context[:controller]
      url, label = LogoLink.target_for(User.current, controller)
      tags = [tag.meta(name: 'branding-logo-link', content: url, data: { label: label })]

      logo = Asset.new('logo').current
      if logo
        tags << tag.meta(name: 'branding-logo', content: controller.branding_asset_path('logo', v: logo['digest']))
      end

      # Das Stylesheet trägt auch die Darstellung des Begrüßungstitels auf der
      # Anmeldeseite – es wird also auch ohne Logo gebraucht, sobald ein Titel
      # gesetzt ist.
      if logo || Settings.custom_login_title.present?
        tags << stylesheet_link_tag('branding', plugin: 'redmine_branding')
      end
      tags << javascript_include_tag('branding', plugin: 'redmine_branding', defer: true) if logo

      safe_join(tags, "\n")
    end

    def view_account_login_top(context = {})
      parts = []
      logo = Settings.login_logo? ? Asset.new('logo').current : nil
      if logo
        url = context[:controller].branding_asset_path('logo', v: logo['digest'])
        parts << tag.div(class: 'branding-login-logo') do
          tag.img(src: url, alt: Setting.app_title)
        end
      end

      title = Settings.custom_login_title
      parts << tag.h2(title, class: 'branding-login-title') if title.present?

      safe_join(parts, "\n")
    end

    render_on :view_my_account_preferences, partial: 'branding/user_preference'
    render_on :view_users_form_preferences, partial: 'branding/user_preference'
    render_on :view_layouts_base_body_bottom, partial: 'branding/version_footer'
  end
end
