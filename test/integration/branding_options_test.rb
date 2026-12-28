# frozen_string_literal: true

require File.expand_path('../test_helper', __dir__)

# White-Label-Optionen: App-Name, Fuß, Hilfe-Menü, Anmeldeseite, eigenes CSS
class BrandingOptionsTest < Redmine::IntegrationTest
  include RedmineBranding::TestHelper

  fixtures :users, :email_addresses, :user_preferences, :roles, :members, :member_roles,
           :projects, :enabled_modules

  def setup
    reset_branding
  end

  def teardown
    reset_branding
  end

  # --- Eigener App-Name ------------------------------------------------------

  def test_eigener_app_name_steht_serverseitig_im_titel
    RedmineBranding::Settings.write('whitelabel_app_name' => 'Synora Workspace')

    get '/projects'
    assert_select 'title', /Synora Workspace/
    assert_select '#header h1', /Synora Workspace/
  end

  def test_ohne_eigenen_app_name_bleibt_redmine_im_titel
    get '/projects'
    assert_select 'title', /Redmine/
  end

  # --- Eigenes CSS -----------------------------------------------------------

  def test_eigenes_css_kann_den_style_block_nicht_beenden
    RedmineBranding::Settings.write('custom_css' => 'body { color: red; } </style><script>alert(1)</script>')

    get '/projects'
    assert_response :success
    assert_includes response.body, 'color: red'
    assert_no_match %r{</style>\s*<script>alert}i, response.body
    assert_select 'script', text: /alert\(1\)/, count: 0
  end

  # --- Eigener Fuß -----------------------------------------------------------

  def test_eigener_footer_bleibt_erhalten
    RedmineBranding::Settings.write('override_footer' => '1', 'custom_footer' => 'Powered by <b>Synora</b>')

    get '/projects'
    assert_includes response.body, 'Powered by'
    assert_includes response.body, 'Synora'
    assert_includes response.body, 'footer.innerHTML'
  end

  def test_eigener_footer_wird_von_skripten_befreit
    RedmineBranding::Settings.write(
      'override_footer' => '1',
      'custom_footer' => 'Powered by <b>Synora</b><script>alert(1)</script><img src="/x.png" onerror="alert(1)">'
    )

    get '/projects'
    assert_includes response.body, 'Synora'
    assert_no_match(/alert\(1\)/, response.body)
    assert_no_match(/onerror/, response.body)
  end

  def test_version_im_fuss_abschaltbar
    get '/projects'
    assert_includes response.body, 'branding-version'

    RedmineBranding::Settings.write('show_version_footer' => '0')
    get '/projects'
    assert_not_includes response.body, 'branding-version'
  end

  # --- Hilfe-Menü ------------------------------------------------------------

  def test_hilfe_adresse_wird_gespeichert
    log_user('admin', 'admin')
    post '/admin/branding/options',
         params: { rebrand_help_menu: '1', help_macros_enabled: '1',
                   help_macros_label: 'Wiki', help_macros_url: '/help/wiki_syntax_detailed' }
    assert_redirected_to '/admin/branding'

    values = RedmineBranding::Settings.read
    assert_equal '1', values['help_macros_enabled']
    assert_equal 'Wiki', values['help_macros_label']
    assert_equal '/help/wiki_syntax_detailed', values['help_macros_url']
  end

  def test_ungueltige_hilfe_adresse_wird_abgelehnt
    log_user('admin', 'admin')
    post '/admin/branding/options', params: { help_macros_url: 'javascript:alert(1)' }
    assert_redirected_to '/admin/branding'

    expected = I18n.t(:error_branding_help_url, field: I18n.t(:help_branding_macros, locale: :en), locale: :en)
    assert_equal expected, flash[:error]
    assert_equal '', RedmineBranding::Settings.read['help_macros_url'].to_s
  end

  def test_hilfe_eintrag_wird_serverseitig_ausgeblendet
    get '/projects'
    assert_select 'a.help', 1

    RedmineBranding::Settings.write('rebrand_help_menu' => '1', 'hide_help_menu' => '1')
    get '/projects'
    assert_select 'a.help', 0
    assert_not_includes response.body, 'redmine.org/guide'
  end

  def test_hilfe_eintrag_bekommt_eigene_adresse_und_beschriftung
    RedmineBranding::Settings.write('rebrand_help_menu' => '1',
                                    'help_guide_enabled' => '1',
                                    'help_custom_guide_label' => 'Handbuch',
                                    'help_custom_guide_url' => 'https://docs.example.com/guide')

    get '/projects'
    assert_select 'a.help', text: 'Handbuch', count: 1
    assert_select 'a.help[href="https://docs.example.com/guide"]', 1
    assert_not_includes response.body, 'redmine.org/guide'
  end

  def test_abgewaehlte_anleitung_blendet_den_eintrag_aus
    RedmineBranding::Settings.write('rebrand_help_menu' => '1', 'help_guide_enabled' => '0')

    get '/projects'
    assert_select 'a.help', 1
    assert_includes response.body, 'help_item_redmine_guide'
  end

  def test_altes_hilfe_skript_nur_bei_angepasstem_menue
    get '/projects'
    assert_not_includes response.body, 'helpItems'

    RedmineBranding::Settings.write('rebrand_help_menu' => '1')
    get '/projects'
    assert_includes response.body, 'helpItems'
  end

  # --- Anmeldeseite ----------------------------------------------------------

  def test_eigener_begruessungstitel_steht_serverseitig_im_html
    RedmineBranding::Settings.write('custom_login_title' => 'Willkommen bei Synora')

    get '/login'
    assert_select 'h2.branding-login-title', text: 'Willkommen bei Synora'
    assert_select '.branding-login-title + #login-form', 1
  end

  # --- Administration → Informationen ----------------------------------------

  # Eine Administrationsseite mit Seitenleiste (#admin-menu). Die Startseite
  # /admin ist ungeeignet: andere Plugins (z. B. redmine_admin_cards) ersetzen
  # sie durch eigene Kacheln; in Redmine 7 heißt die Einstellungsseite /settings.

  def test_information_steht_im_adminmenue
    log_user('admin', 'admin')
    get '/admin/plugins'
    assert_response :success
    assert_select '#admin-menu a[href="/admin/info"]', 1
  end

  def test_information_wird_serverseitig_ausgeblendet
    RedmineBranding::Settings.write('hide_admin_info' => '1')
    log_user('admin', 'admin')

    get '/admin/plugins'
    assert_response :success
    assert_select '#admin-menu a[href="/admin/info"]', 0
    assert_select '#admin-menu a', minimum: 1
  end

  def test_information_seite_bleibt_erreichbar
    RedmineBranding::Settings.write('hide_admin_info' => '1')
    log_user('admin', 'admin')

    get '/admin/info'
    assert_response :success
  end

  # --- Einstellungsseite -----------------------------------------------------

  def test_einstellungsformular_enthaelt_alle_bereiche
    log_user('admin', 'admin')
    get '/admin/branding'
    assert_response :success

    assert_select 'form#branding-options-form fieldset', 10
    assert_select 'form#branding-options-form input[name=whitelabel_app_name]'
    assert_select 'form#branding-options-form input[type=checkbox][name=rebrand_help_menu]'
    assert_select 'form#branding-options-form input[type=checkbox][name=hide_help_menu]'
    assert_select 'form#branding-options-form input[name=custom_login_title]'
    assert_select 'form#branding-options-form textarea[name=custom_css]'
    assert_select 'form#branding-options-form input[type=number][name=logo_max_height]'
    assert_select 'form#branding-options-form input[name=theme_color]'
    assert_select 'form#branding-options-form textarea[name=banner_text]'
    assert_select 'form#branding-options-form input[type=checkbox][name=mail_branding_enabled]'
    assert_select 'form#branding-options-form select[name=logo_type]'
    assert_select 'form#branding-options-form select[name=logo_position]'
    assert_select 'form#branding-options-form input[name=logo_text]'
    assert_select 'form#branding-options-form input[name=logo_text_color]'
    assert_select 'form#branding-options-form input[name=theme_color_dark]'
  end

  def test_ausgeblendetes_hilfe_menue_loescht_die_eintraege_nicht
    RedmineBranding::Settings.write('help_macros_label' => 'Wiki', 'help_macros_url' => '/help/wiki_syntax')

    log_user('admin', 'admin')
    # "Ganzes Hilfe-Menü ausblenden" schickt die Zeilen nicht mit
    post '/admin/branding/options', params: { hide_help_menu: '1' }
    assert_redirected_to '/admin/branding'

    values = RedmineBranding::Settings.read
    assert_equal '1', values['hide_help_menu']
    assert_equal 'Wiki', values['help_macros_label']
    assert_equal '/help/wiki_syntax', values['help_macros_url']
  end

  def test_geleertes_feld_wird_geleert
    RedmineBranding::Settings.write('help_macros_label' => 'Wiki')

    log_user('admin', 'admin')
    post '/admin/branding/options', params: { help_macros_label: '' }
    assert_redirected_to '/admin/branding'

    assert_equal '', RedmineBranding::Settings.read['help_macros_label']
  end

  def test_alle_optionen_werden_gespeichert
    log_user('admin', 'admin')
    post '/admin/branding/options',
         params: {
           whitelabel_app_name: ' Synora ', custom_login_title: ' Login ', custom_css: 'body { }',
           custom_footer: ' footer ', show_version_footer: '0', override_footer: '1',
           hide_admin_info: '1', rebrand_help_menu: '1', hide_help_menu: '1',
           help_changelog_enabled: '1', help_changelog_label: ' Neu ', help_changelog_url: '/news'
         }
    assert_redirected_to '/admin/branding'

    values = RedmineBranding::Settings.read
    assert_equal 'Synora', values['whitelabel_app_name']
    assert_equal 'Login', values['custom_login_title']
    assert_equal 'footer', values['custom_footer']
    assert_equal '0', values['show_version_footer']
    assert_equal '1', values['override_footer']
    assert_equal '1', values['hide_admin_info']
    assert_equal '1', values['rebrand_help_menu']
    assert_equal '1', values['hide_help_menu']
    assert_equal '1', values['help_changelog_enabled']
    assert_equal 'Neu', values['help_changelog_label']
    assert_equal '/news', values['help_changelog_url']
  end
end
