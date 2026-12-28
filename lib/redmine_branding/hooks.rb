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

      tags << tag.style(ui_theme_css.html_safe, id: 'branding-ui-theme') if Settings.enabled?('ui_theme_enabled')
      if Settings.enabled?('ui_admin_top_nav')
        tags << tag.style(admin_top_nav_css.html_safe, id: 'branding-admin-top-nav-css')
      end
      if Settings.rebrand_help_menu?
        if Settings.hide_help_menu?
          tags << tag.style('#top-menu a.help, #top-menu li:has(> a.help) { display: none !important; }'.html_safe, id: 'branding-hide-help')
        else
          css = help_menu_items_css
          tags << tag.style(css.html_safe, id: 'branding-help-items') if css.present?
          js = help_menu_items_js
          tags << tag.script(js.html_safe, id: 'branding-help-items-js') if js.present?
        end
      end
      if Settings.enabled?('ui_theme_enabled') || Settings.enabled?('ui_admin_top_nav')
        tags << tag.script(ui_theme_js.html_safe, id: 'branding-ui-theme-js')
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

    def help_menu_items_css
      class_map = {
        'help_guide_enabled' => 'help_item_redmine_guide',
        'help_macros_enabled' => 'help_item_macros',
        'help_changelog_enabled' => 'help_item_changelog',
        'help_security_enabled' => 'help_item_security_advisories'
      }
      rules = []
      class_map.each do |key, css_class|
        next if Settings.enabled?(key)

        rules << "#top-menu ul.menu-children li:has(> a.#{css_class}), #top-menu a.#{css_class} { display: none !important; }"
      end
      if !Settings.enabled?('help_changelog_enabled') && !Settings.enabled?('help_security_enabled')
        rules << '#top-menu ul.menu-children li:has(> hr) { display: none !important; }'
      end
      rules.join("\n")
    end

    def help_menu_items_js
      class_map = {
        'help_item_redmine_guide' => ['help_guide_enabled', 'help_custom_guide_label', 'help_custom_guide_url'],
        'help_item_macros' => ['help_macros_enabled', 'help_macros_label', 'help_macros_url'],
        'help_item_changelog' => ['help_changelog_enabled', 'help_changelog_label', 'help_changelog_url'],
        'help_item_security_advisories' => ['help_security_enabled', 'help_security_label', 'help_security_url']
      }
      updates = []
      class_map.each do |css_class, (enabled_key, label_key, url_key)|
        next unless Settings.enabled?(enabled_key)

        label = Settings.text(label_key)
        url = Settings.text(url_key)
        url = '' unless url.present? && LogoLink.valid_url?(url)
        next if label.blank? && url.blank?

        updates << { cls: css_class, label: label, url: url }
      end
      return '' if updates.empty?

      <<~JS
        document.addEventListener('DOMContentLoaded', function() {
          var updates = #{updates.to_json};
          var apply = function() {
            updates.forEach(function(item) {
              document.querySelectorAll('#top-menu ul.menu-children a.' + item.cls).forEach(function(a) {
                if (item.label) a.textContent = item.label;
                if (item.url) a.setAttribute('href', item.url);
              });
            });
          };
          apply();
          setTimeout(apply, 50);
          setTimeout(apply, 250);
        });
      JS
    end

    def ui_theme_css
      topbar = valid_hex(Settings.text('ui_topbar_color'), '#1e3a5f')
      header = valid_hex(Settings.text('ui_header_color'), '#f1f5f9')
      subnav = valid_hex(Settings.text('ui_subnav_color'), '#264568')
      accent = valid_hex(Settings.text('ui_accent_color'), '#f97316')
      surface = valid_hex(Settings.text('ui_surface_color'), '#f8fafc')
      sidebar = valid_hex(Settings.text('ui_sidebar_color'), '#f6f6fa')
      card = valid_hex(Settings.text('ui_card_color'), '#ffffff')
      text_color = valid_hex(Settings.text('ui_text_color'), '#181c25')
      admin_top = Settings.enabled?('ui_admin_top_nav')

      css = <<~CSS
        #top-menu {
          background: #{topbar} !important;
          padding: 8px 18px;
          font-size: 12px;
          display: flex;
          align-items: center;
          flex-wrap: wrap;
          gap: 10px;
          min-height: 44px;
          height: auto;
        }
        #top-menu a { color: #e2e8f0 !important; text-transform: uppercase; font-weight: 500; letter-spacing: 0.02em; }
        #top-menu a:hover { color: #ffffff !important; }
        #top-menu .branding-logo { margin-inline-end: 12px; order: -2; }
        #top-menu > ul { display: flex; flex-wrap: wrap; align-items: center; gap: 6px; float: none !important; margin: 0; padding: 0; }
        #top-menu #loggedas { float: none !important; margin-left: auto !important; color: #cbd5e1 !important; font-size: 12px; }
        #top-menu #account { float: none !important; margin-left: 10px !important; display: flex; align-items: center; gap: 6px; }
        #top-menu #account ul { display: flex; align-items: center; gap: 6px; margin: 0; padding: 0; }
        #header {
          background: #{header} !important;
          color: #0f172a !important;
          padding: 12px 18px 10px;
          border-bottom: 1px solid #e2e8f0;
          min-height: auto;
          display: flex;
          flex-wrap: wrap;
          align-items: center;
          justify-content: space-between;
          gap: 10px;
        }
        #header h1, #header h1 a { color: #0f172a !important; margin: 0; font-size: 18px; font-weight: 600; order: 1; }
        #header #quick-search { float: none !important; position: static !important; margin: 0; display: flex; align-items: center; gap: 8px; order: 2; }
        #header #quick-search label, #header #quick-search a { color: #334155 !important; }
        #header #quick-search input[type="text"],
        #header #quick-search select {
          border: 1px solid #cbd5e1;
          border-radius: 6px;
          padding: 5px 10px;
          background: #ffffff;
          color: #0f172a;
        }
        #main-menu, #branding-admin-top-nav {
          background: #{subnav} !important;
          border-radius: 8px;
          margin: 4px 0 6px;
          padding: 5px 10px;
          box-shadow: 0 2px 6px rgba(15, 23, 42, 0.14);
          position: static !important;
          width: 100%;
          box-sizing: border-box;
          order: 3;
        }
        #main-menu:empty, #main-menu:not(:has(li)) { display: none !important; }
        #main-menu ul, #branding-admin-top-nav ul { display: flex; flex-wrap: wrap; align-items: center; gap: 4px; margin: 0; padding: 0; list-style: none; }
        #main-menu li a, #branding-admin-top-nav li a {
          color: #e2e8f0 !important;
          border-radius: 6px;
          padding: 6px 11px;
          font-size: 11.5px;
          text-transform: uppercase;
          font-weight: 500;
          letter-spacing: 0.02em;
          text-decoration: none;
          display: inline-flex;
          align-items: center;
          gap: 5px;
        }
        #branding-admin-top-nav li a span,
        #branding-admin-top-nav li a svg,
        #main-menu li a svg {
          color: #e2e8f0 !important;
          stroke: currentColor !important;
        }
        #main-menu li a:hover, #branding-admin-top-nav li a:hover,
        #branding-admin-top-nav li a:hover span { background: rgba(255, 255, 255, 0.1) !important; color: #ffffff !important; }
        #main-menu li a.selected, #branding-admin-top-nav li a.selected,
        #branding-admin-top-nav li a.selected span { background: rgba(255, 255, 255, 0.16) !important; color: #{accent} !important; font-weight: 600; }
        #branding-admin-top-nav .branding-nav-group { position: relative; }
        #branding-admin-top-nav .branding-nav-trigger {
          background: transparent;
          border: none;
          color: #e2e8f0;
          border-radius: 6px;
          padding: 6px 12px;
          font-size: 11.5px;
          text-transform: uppercase;
          font-weight: 600;
          letter-spacing: 0.03em;
          cursor: pointer;
          display: inline-flex;
          align-items: center;
          gap: 5px;
        }
        #branding-admin-top-nav .branding-nav-trigger:hover { background: rgba(255, 255, 255, 0.12); color: #ffffff; }
        #branding-admin-top-nav .branding-nav-dropdown {
          display: none;
          position: absolute;
          top: 100%;
          left: 0;
          min-width: 220px;
          background: #{subnav};
          border: 1px solid rgba(255, 255, 255, 0.12);
          border-radius: 8px;
          padding: 6px;
          box-shadow: 0 10px 25px rgba(15, 23, 42, 0.28);
          z-index: 1000;
          flex-direction: column !important;
          align-items: stretch !important;
        }
        #branding-admin-top-nav .branding-nav-group:hover .branding-nav-dropdown,
        #branding-admin-top-nav .branding-nav-group.is-open .branding-nav-dropdown { display: flex; }
        #branding-admin-top-nav .branding-nav-dropdown li a { width: 100%; box-sizing: border-box; white-space: nowrap; }
        #main { background: #{surface}; color: #{text_color}; }
        #sidebar { background: #{sidebar}; color: #{text_color}; }
        .box {
          background: #{card};
          border: 1px solid #e2e8f0;
          border-radius: 8px;
          box-shadow: 0 1px 2px rgba(15, 23, 42, 0.04);
        }
        .contextual a.icon-add, input[type="submit"].button-positive {
          background: #{accent} !important;
          border-color: #{accent} !important;
          color: #ffffff !important;
          border-radius: 6px;
          padding: 6px 14px;
          font-weight: 600;
        }
        table.list {
          background: #ffffff;
          border: 1px solid #e2e8f0;
          border-radius: 8px;
          overflow: hidden;
        }
        table.list thead th { background: #f8fafc; color: #334155; }
      CSS

      if admin_top
        css += <<~CSS
          #main:has(#admin-menu) #sidebar,
          #main:has(#admin-menu) #sidebar-switch-panel {
            display: none !important;
          }
          #main:has(#admin-menu) #content {
            width: 100% !important;
            max-width: none !important;
            margin-right: 0 !important;
            box-sizing: border-box;
          }
          #branding-admin-top-nav { display: block; }
          #branding-admin-top-nav h3,
          #branding-admin-top-nav .admin-menu-filter,
          #branding-admin-top-nav input { display: none !important; }
        CSS
      end

      css
    end

    def admin_top_nav_css
      subnav = valid_hex(Settings.text('ui_subnav_color'), '#264568')
      accent = valid_hex(Settings.text('ui_accent_color'), '#f97316')
      <<~CSS
        #main:has(#admin-menu) #sidebar,
        #main:has(#admin-menu) #sidebar-switch-panel { display: none !important; }
        #main:has(#admin-menu) #content {
          width: 100% !important;
          max-width: none !important;
          margin-right: 0 !important;
          box-sizing: border-box;
        }
        #branding-admin-top-nav {
          display: block;
          background: #{subnav};
          border-radius: 8px;
          margin: 8px 12px 6px;
          padding: 5px 18px;
          box-shadow: 0 2px 6px rgba(15, 23, 42, 0.14);
          width: calc(100% - 24px);
          box-sizing: border-box;
          order: 3;
        }
        #branding-admin-top-nav h3,
        #branding-admin-top-nav .admin-menu-filter,
        #branding-admin-top-nav input { display: none !important; }
        #branding-admin-top-nav ul { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 4px; margin: 0; padding: 0; list-style: none; }
        #branding-admin-top-nav li a {
          color: #e2e8f0 !important;
          border-radius: 6px;
          padding: 6px 11px;
          font-size: 11.5px;
          text-transform: uppercase;
          font-weight: 500;
          letter-spacing: 0.02em;
          text-decoration: none;
          display: inline-flex;
          align-items: center;
          gap: 5px;
        }
        #branding-admin-top-nav li a span,
        #branding-admin-top-nav li a svg { color: #e2e8f0 !important; stroke: currentColor !important; }
        #branding-admin-top-nav li a:hover,
        #branding-admin-top-nav li a:hover span { background: rgba(255, 255, 255, 0.1) !important; color: #ffffff !important; }
        #branding-admin-top-nav li a.selected,
        #branding-admin-top-nav li a.selected span { background: rgba(255, 255, 255, 0.16) !important; color: #{accent} !important; font-weight: 600; }
        #branding-admin-top-nav .branding-nav-group { position: relative; }
        #branding-admin-top-nav .branding-nav-trigger {
          background: transparent; border: none; color: #e2e8f0; border-radius: 6px;
          padding: 6px 12px; font-size: 11.5px; text-transform: uppercase; font-weight: 600;
          letter-spacing: 0.03em; cursor: pointer; display: inline-flex; align-items: center; gap: 5px;
        }
        #branding-admin-top-nav .branding-nav-trigger:hover { background: rgba(255, 255, 255, 0.12); color: #ffffff; }
        #branding-admin-top-nav .branding-nav-dropdown {
          display: none; position: absolute; top: 100%; left: 0; min-width: 220px;
          background: #{subnav}; border: 1px solid rgba(255, 255, 255, 0.12); border-radius: 8px;
          padding: 6px; box-shadow: 0 10px 25px rgba(15, 23, 42, 0.28); z-index: 1000;
          flex-direction: column !important; align-items: stretch !important;
        }
        #branding-admin-top-nav .branding-nav-group:hover .branding-nav-dropdown,
        #branding-admin-top-nav .branding-nav-group.is-open .branding-nav-dropdown { display: flex; }
        #branding-admin-top-nav .branding-nav-dropdown li a { width: 100%; box-sizing: border-box; white-space: nowrap; }
      CSS
    end

    def ui_theme_js
      admin_top = Settings.enabled?('ui_admin_top_nav') ? 'true' : 'false'
      <<~JS
        document.addEventListener('DOMContentLoaded', function() {
          var moveLogo = function() {
            var topMenu = document.getElementById('top-menu');
            var logo = document.querySelector('#header h1 > .branding-logo');
            if (topMenu && logo && logo.parentElement.id !== 'top-menu') {
              topMenu.insertBefore(logo, topMenu.firstChild);
            }
          };
          var moveAdminMenu = function() {
            if (!#{admin_top}) return;
            var header = document.getElementById('header');
            var adminMenu = document.getElementById('admin-menu');
            if (!header || !adminMenu || document.getElementById('branding-admin-top-nav')) return;

            var groupMap = {
              core: ['projects', 'users', 'groups', 'roles', 'roles-and-permissions'],
              configuration: ['trackers', 'issue-statuses', 'workflows', 'custom-fields', 'enumerations', 'settings', 'ldap-authentication', 'applications', 'webhooks'],
              system: ['plugins', 'info', 'information']
            };
            var buckets = { Core: [], Configuration: [], Plugins: [], System: [] };

            adminMenu.querySelectorAll('a').forEach(function(link) {
              var cls = (link.className || '').toLowerCase();
              var href = (link.getAttribute('href') || '').toLowerCase();
              var target = 'Plugins';
              var matchKey = function(list) {
                return list.some(function(k) { return cls.indexOf(k) !== -1 || href.indexOf('/' + k) !== -1; });
              };
              if (matchKey(groupMap.core)) target = 'Core';
              else if (matchKey(groupMap.configuration)) target = 'Configuration';
              else if (matchKey(groupMap.system)) target = 'System';
              buckets[target].push(link.cloneNode(true));
            });

            var nav = document.createElement('div');
            nav.id = 'branding-admin-top-nav';
            var ul = document.createElement('ul');

            var groupIcons = {
              Core: '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="7" height="7"/><rect x="14" y="3" width="7" height="7"/><rect x="14" y="14" width="7" height="7"/><rect x="3" y="14" width="7" height="7"/></svg>',
              Configuration: '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 1 1-4 0v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 1 1 0-4h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 1 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9c.26.604.852.997 1.51 1H21a2 2 0 1 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z"/></svg>',
              Plugins: '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2v4M12 18v4M4.93 4.93l2.83 2.83M16.24 16.24l2.83 2.83M2 12h4M18 12h4M4.93 19.07l2.83-2.83M16.24 7.76l2.83-2.83"/></svg>',
              System: '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="3" width="20" height="14" rx="2" ry="2"/><line x1="8" y1="21" x2="16" y2="21"/><line x1="12" y1="17" x2="12" y2="21"/></svg>'
            };

            Object.keys(buckets).forEach(function(label) {
              if (buckets[label].length === 0) return;
              var li = document.createElement('li');
              li.className = 'branding-nav-group';
              var btn = document.createElement('button');
              btn.type = 'button';
              btn.className = 'branding-nav-trigger';
              btn.innerHTML = (groupIcons[label] || '') + '<span>' + label + ' \u25BE</span>';
              btn.addEventListener('click', function(e) {
                e.stopPropagation();
                var open = li.classList.contains('is-open');
                nav.querySelectorAll('.branding-nav-group.is-open').forEach(function(g) { g.classList.remove('is-open'); });
                if (!open) li.classList.add('is-open');
              });
              var dd = document.createElement('ul');
              dd.className = 'branding-nav-dropdown';
              buckets[label].forEach(function(a) {
                var item = document.createElement('li');
                item.appendChild(a);
                dd.appendChild(item);
              });
              li.appendChild(btn);
              li.appendChild(dd);
              ul.appendChild(li);
            });

            document.addEventListener('click', function() {
              nav.querySelectorAll('.branding-nav-group.is-open').forEach(function(g) { g.classList.remove('is-open'); });
            });

            if (ul.children.length > 0) {
              nav.appendChild(ul);
              header.appendChild(nav);
            }
          };
          moveLogo();
          moveAdminMenu();
          setTimeout(moveLogo, 50);
          setTimeout(moveAdminMenu, 50);
        });
      JS
    end

    def valid_hex(value, fallback)
      v = value.to_s.strip
      return v if v.length == 7 && v.start_with?('#')
      return v if v.length == 4 && v.start_with?('#')

      fallback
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
