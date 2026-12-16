# frozen_string_literal: true

require File.expand_path('../test_helper', __dir__)

# Text-Logo, Position, Dunkelmodus-Zusammenarbeit und die JSON-Schnittstelle
class BrandingMoreTest < Redmine::IntegrationTest
  include RedmineBranding::TestHelper

  fixtures :users, :email_addresses, :user_preferences, :roles, :members, :member_roles,
           :projects, :enabled_modules, :tokens

  def setup
    reset_branding
  end

  def teardown
    reset_branding
  end

  # --- Text-Logo -------------------------------------------------------------

  def test_text_logo_als_art_gewaehlt
    RedmineBranding::Settings.write('logo_type' => 'text', 'logo_text' => 'Synora')

    get '/projects'
    assert_select 'meta[name="branding-logo-text"][content="Synora"]', 1
    assert_select 'meta[name="branding-logo"]', 0
    assert_select 'script[src*="branding"]', 1
    assert_select 'link[rel=stylesheet][href*="branding"]', 1
  end

  def test_text_logo_auf_der_anmeldeseite
    RedmineBranding::Settings.write('logo_type' => 'text', 'logo_text' => 'Synora',
                                    'logo_first_letter_color' => '#dc2626')

    get '/login'
    assert_select '.branding-login-logo .branding-logo-text'
    assert_select '.branding-login-logo .branding-logo-first-letter', text: 'S'
    assert_select '.branding-login-logo .branding-logo-rest', text: 'ynora'
  end

  def test_text_logo_bleibt_weg_ohne_text_und_bild
    get '/projects'
    assert_select 'meta[name="branding-logo-text"]', 0
    assert_select 'meta[name="branding-logo"]', 0
  end

  def test_ohne_bild_aber_mit_text_gilt_das_textlogo
    RedmineBranding::Settings.write('logo_text' => 'Meine Firma')

    get '/projects'
    assert_select 'meta[name="branding-logo-text"][content="Meine Firma"]', 1
  end

  def test_textlogo_ohne_eigenen_text_nimmt_den_app_namen
    RedmineBranding::Settings.write('logo_type' => 'text', 'whitelabel_app_name' => 'Synora Workspace')

    get '/projects'
    assert_select 'meta[name="branding-logo-text"][content="Synora Workspace"]', 1
  end

  def test_textlogo_nicht_bei_hochgeladenem_bild_und_art_bild
    store_branding('logo')
    RedmineBranding::Settings.write('logo_text' => 'Meine Firma')

    get '/projects'
    assert_select 'meta[name="branding-logo"]', 1
    assert_select 'meta[name="branding-logo-text"]', 0
  end

  # --- Position --------------------------------------------------------------

  def test_position_steht_als_meta
    get '/projects'
    assert_select 'meta[name="branding-logo-position"][content="left"]', 1

    RedmineBranding::Settings.write('logo_position' => 'center')
    get '/projects'
    assert_select 'meta[name="branding-logo-position"][content="center"]', 1
  end

  def test_unbekannte_position_faellt_auf_links_zurueck
    RedmineBranding::Settings.write('logo_position' => 'rechts')

    assert_equal 'left', RedmineBranding::Settings.logo_position
  end

  # --- Dunkelmodus-Zusammenarbeit -------------------------------------------

  def test_theme_color_hell_und_dunkel
    RedmineBranding::Settings.write('theme_color' => '#1e293b', 'theme_color_dark' => '#0f172a')

    get '/projects'
    assert_select 'meta[name=theme-color][content="#1e293b"][data-branding-dark="#0f172a"]', 1
    assert_select 'meta[name=theme-color][media="(prefers-color-scheme: dark)"][content="#0f172a"]', 1
  end

  def test_dunkle_theme_color_allein
    RedmineBranding::Settings.write('theme_color_dark' => '#0f172a')

    get '/projects'
    assert_select 'meta[name=theme-color][media="(prefers-color-scheme: dark)"][content="#0f172a"]', 1
    assert_select 'meta[name=theme-color][data-branding-dark]', 0
  end

  def test_ungueltige_farbe_wird_abgelehnt
    log_user('admin', 'admin')
    post '/admin/branding/options', params: { logo_text_color: 'rot' }

    expected = I18n.t(:error_branding_color, field: I18n.t(:field_branding_logo_text_color, locale: :en), locale: :en)
    assert_equal expected, flash[:error]
    assert_equal '', RedmineBranding::Settings.read['logo_text_color'].to_s
  end

  # --- JSON-Schnittstelle: Beschreibung -------------------------------------

  def test_beschreibung_ist_oeffentlich
    store_branding('logo')
    RedmineBranding::Settings.write('theme_color' => '#1e293b', 'logo_position' => 'center')

    with_settings login_required: '1' do
      get '/branding.json'
      assert_response :success
      assert_equal 'application/json', response.media_type
    end

    payload = JSON.parse(response.body)
    assert_equal 'Redmine', payload['app_name']
    assert_equal '#1e293b', payload['theme_color']
    assert_equal 'center', payload['logo_position']
    assert_equal 'image', payload['logo_type']
    assert_match %r{\A/branding/logo\?v=\h{16}\z}, payload['logo']['url']
    assert_equal 'image/png', payload['logo']['content_type']
    assert_nil payload['favicon']
  end

  def test_beschreibung_nennt_textlogo_und_manifest
    RedmineBranding::Settings.write('logo_type' => 'text', 'logo_text' => 'Synora')

    get '/branding.json'
    payload = JSON.parse(response.body)
    assert_equal 'text', payload['logo_type']
    assert_equal 'Synora', payload['logo_text']
    assert_equal '/branding/manifest', payload['manifest_url']
  end

  # --- JSON-Schnittstelle: Export und Import --------------------------------

  def test_export_braucht_anmeldung
    with_settings rest_api_enabled: '1' do
      get '/branding/export.json'
      assert_response :unauthorized
    end
  end

  def test_export_braucht_berechtigung
    with_settings rest_api_enabled: '1' do
      get '/branding/export.json', headers: { 'X-Redmine-API-Key' => User.find(2).api_key }
      assert_response :forbidden
    end
  end

  def test_export_mit_schluessel
    store_branding('logo')
    RedmineBranding::Settings.write('whitelabel_app_name' => 'Synora')

    with_settings rest_api_enabled: '1' do
      get '/branding/export.json', headers: { 'X-Redmine-API-Key' => User.find(1).api_key }
      assert_response :success
    end

    payload = JSON.parse(response.body)
    assert_equal 1, payload['format']
    assert_equal 'Synora', payload['settings']['whitelabel_app_name']
    assert payload['assets'].key?('logo')
  end

  def test_import_mit_schluessel_und_json_koerper
    RedmineBranding::Portable.export
    payload = { 'format' => 1, 'settings' => { 'whitelabel_app_name' => 'Von API' }, 'assets' => {} }

    with_settings rest_api_enabled: '1' do
      post '/branding/import.json',
           params: payload.to_json,
           headers: { 'CONTENT_TYPE' => 'application/json', 'X-Redmine-API-Key' => User.find(1).api_key }
      assert_response :success
    end

    body = JSON.parse(response.body)
    assert_equal 1, body['imported']['settings']
    assert_equal 'Von API', RedmineBranding::Settings.read['whitelabel_app_name']
  end

  def test_import_mit_schluessel_ohne_berechtigung
    with_settings rest_api_enabled: '1' do
      post '/branding/import.json',
           params: { 'format' => 1, 'settings' => {}, 'assets' => {} }.to_json,
           headers: { 'CONTENT_TYPE' => 'application/json', 'X-Redmine-API-Key' => User.find(2).api_key }
      assert_response :forbidden
    end
  end

  def test_import_mit_falschem_koerper
    with_settings rest_api_enabled: '1' do
      post '/branding/import.json',
           params: { 'format' => 99 }.to_json,
           headers: { 'CONTENT_TYPE' => 'application/json', 'X-Redmine-API-Key' => User.find(1).api_key }
      assert_response :unprocessable_entity
    end
  end
end
