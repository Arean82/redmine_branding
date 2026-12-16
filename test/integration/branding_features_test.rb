# frozen_string_literal: true

require File.expand_path('../test_helper', __dir__)

# Neue Funktionen: Größen, dunkles Logo, Hinweisbalken, Anmeldehintergrund,
# Manifest, Farbe, Mail-Branding, Export/Import, Protokoll, Berechtigung
class BrandingFeaturesTest < Redmine::IntegrationTest
  include RedmineBranding::TestHelper

  fixtures :users, :email_addresses, :user_preferences, :roles, :members, :member_roles,
           :projects, :enabled_modules

  def setup
    reset_branding
  end

  def teardown
    reset_branding
  end

  # --- Logo-Größen -----------------------------------------------------------

  def test_groessen_stehen_als_css_variablen_im_kopf
    store_branding('logo')
    RedmineBranding::Settings.write('logo_max_height' => '48', 'logo_max_width' => '220',
                                    'login_logo_max_height' => '120', 'login_logo_max_width' => '360')

    get '/projects'
    assert_includes response.body, '--branding-logo-max-height: 48px'
    assert_includes response.body, '--branding-logo-max-width: 220px'
    assert_includes response.body, '--branding-login-logo-max-height: 120px'
  end

  def test_groesse_wird_begrenzt
    log_user('admin', 'admin')
    post '/admin/branding/options', params: { logo_max_height: '9999' }

    assert_equal '200', RedmineBranding::Settings.read['logo_max_height']
  end

  # --- Dunkles Logo ----------------------------------------------------------

  def test_dunkles_logo_wird_als_meta_und_als_zweites_bild_ausgegeben
    store_branding('logo')
    store_branding('logo_dark', 'logo.svg', 'image/svg+xml')

    get '/projects'
    assert_select 'meta[name="branding-logo-dark"][content^="/branding/logo_dark"]', 1

    get '/login'
    assert_select '.branding-login-logo img.branding-logo-img-light', 1
    assert_select '.branding-login-logo img.branding-logo-img-dark', 1
    assert_match %r{/branding/logo\?v=\h{16}}, response.body
    assert_match %r{/branding/logo_dark\?v=\h{16}}, response.body
  end

  def test_dunkelmodus_klasse_steuert_das_bild
    css = File.read(File.expand_path('../../assets/stylesheets/branding.css', __dir__))
    assert_includes css, 'html.dark-mode .branding-login-logo .branding-logo-img-dark'
    assert_includes css, 'html.dark-mode .branding-logo .branding-logo-img-dark'
  end

  # --- Hinweisbalken ---------------------------------------------------------

  def test_hinweisbalken_steht_auf_jeder_seite
    RedmineBranding::Settings.write('banner_enabled' => '1', 'banner_text' => 'Wartung <b>Samstag</b>', 'banner_level' => 'warning')

    get '/projects'
    assert_select '.branding-banner.branding-banner-warning', text: /Wartung Samstag/
    assert_select '.branding-banner b', text: 'Samstag'
  end

  def test_hinweisbalken_ohne_text_bleibt_weg
    RedmineBranding::Settings.write('banner_enabled' => '1', 'banner_text' => '')

    get '/projects'
    assert_select '.branding-banner', 0
  end

  # --- Hintergrund der Anmeldeseite -----------------------------------------

  def test_anmeldehintergrund_wird_gesetzt
    store_branding('login_background', 'logo.png', 'image/png')
    RedmineBranding::Settings.write('login_background_enabled' => '1')

    get '/login'
    assert_select '.branding-login-background[style*="/branding/login_background"]', 1
  end

  def test_anmeldehintergrund_abschaltbar
    store_branding('login_background', 'logo.png', 'image/png')

    get '/login'
    assert_select '.branding-login-background', 0
  end

  # --- Manifest, Farbe, Apple-Icon ------------------------------------------

  def test_manifest_und_apple_icon
    store_branding('logo')

    get '/projects'
    assert_select 'link[rel=manifest][href="/branding/manifest"]', 1
    assert_select 'link[rel="apple-touch-icon"][href^="/branding/logo"]', 1

    get '/branding/manifest'
    assert_response :success
    payload = JSON.parse(response.body)
    assert_equal 'Redmine', payload['name']
    assert_equal 1, payload['icons'].size
    assert_equal 'standalone', payload['display']
  end

  def test_manifest_abschaltbar
    store_branding('logo')
    RedmineBranding::Settings.write('pwa_enabled' => '0')

    get '/projects'
    assert_select 'link[rel=manifest]', 0
  end

  def test_farbangabe_wird_ausgegeben_und_geprueft
    RedmineBranding::Settings.write('theme_color' => '#1e293b')
    get '/projects'
    assert_select 'meta[name=theme-color][content="#1e293b"]', 1

    log_user('admin', 'admin')
    post '/admin/branding/options', params: { theme_color: 'rot' }
    expected = I18n.t(:error_branding_color, field: I18n.t(:field_branding_theme_color, locale: :en), locale: :en)
    assert_equal expected, flash[:error]
  end

  # --- Mail-Branding ---------------------------------------------------------

  def test_mail_kopf_bleibt_ohne_schalter_unveraendert
    store_branding('logo')
    with_settings text_formatting: 'textile' do
      assert_equal '', Setting.emails_header.to_s
    end
  end

  def test_mail_kopf_enthaelt_logo
    store_branding('logo')
    RedmineBranding::Settings.write('mail_branding_enabled' => '1')

    with_settings text_formatting: 'textile', host_name: 'example.test', protocol: 'https' do
      assert_includes Setting.emails_header, 'https://example.test/branding/logo'
      assert_includes Setting.emails_header, '!https://example.test/branding/logo'
    end
  end

  def test_mail_kopf_behaelt_eigenen_text
    store_branding('logo')
    RedmineBranding::Settings.write('mail_branding_enabled' => '1')

    with_settings text_formatting: 'textile', emails_header: 'Eigener Kopf' do
      assert_includes Setting.emails_header, 'Eigener Kopf'
      assert_includes Setting.emails_header, '/branding/logo'
    end
  end

  # --- Export und Import -----------------------------------------------------

  def test_export_liefert_json_datei
    log_user('admin', 'admin')
    store_branding('logo')

    get '/admin/branding/export'
    assert_response :success
    assert_equal 'application/json', response.media_type
    payload = JSON.parse(response.body)
    assert_equal 1, payload['format']
    assert payload['assets'].key?('logo')
  end

  def test_import_stellt_einstellungen_wieder_her
    log_user('admin', 'admin')
    RedmineBranding::Settings.write('whitelabel_app_name' => 'Synora')
    payload = RedmineBranding::Portable.export
    reset_branding

    post '/admin/branding/import', params: { file: json_upload(payload) }
    assert_redirected_to '/admin/branding'
    assert_equal 'Synora', RedmineBranding::Settings.read['whitelabel_app_name']
    assert flash[:notice].present?
  end

  def test_import_lehnt_fremde_datei_ab
    log_user('admin', 'admin')

    post '/admin/branding/import', params: { file: json_upload('{"format":99}') }
    assert_redirected_to '/admin/branding'
    assert_equal I18n.t(:error_branding_import_format, locale: :en), flash[:error]
  end

  # --- Protokoll -------------------------------------------------------------

  def test_aenderungen_werden_protokolliert
    log_user('admin', 'admin')
    post '/admin/branding/logo', params: { file: branding_upload('logo.png', 'image/png') }

    entry = RedmineBranding::Audit.recent.first
    assert_equal 'upload', entry['action']
    assert_equal 'admin', entry['user']

    get '/admin/branding'
    assert_select '#branding-audit td', text: 'upload'
  end

  # --- Berechtigung ----------------------------------------------------------

  def test_rolle_mit_berechtigung_darf_branding_verwalten
    role = Role.find(1)
    role.permissions = role.permissions + [:manage_branding]
    role.save!

    log_user('jsmith', 'jsmith')
    get '/admin/branding'
    assert_response :success

    post '/admin/branding/options', params: { whitelabel_app_name: 'Synora' }
    assert_equal 'Synora', RedmineBranding::Settings.read['whitelabel_app_name']
  end

  def test_ohne_berechtigung_kein_zugriff
    log_user('dlopper', 'foo')
    get '/admin/branding'
    assert_response :forbidden
  end

  private

  def json_upload(payload)
    body = payload.is_a?(String) ? payload : payload.to_json
    Rack::Test::UploadedFile.new(StringIO.new(body), 'application/json', original_filename: 'branding.json')
  end
end
