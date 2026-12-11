# frozen_string_literal: true

require File.expand_path('../test_helper', __dir__)

class PortableTest < ActiveSupport::TestCase
  include RedmineBranding::TestHelper

  def setup
    reset_branding
  end

  def teardown
    reset_branding
  end

  def test_export_enthaelt_einstellungen_und_bilder
    RedmineBranding::Settings.write('whitelabel_app_name' => 'Synora', 'banner_enabled' => '1')
    store_branding('logo')

    payload = RedmineBranding::Portable.export
    assert_equal 1, payload['format']
    assert_equal 'Synora', payload['settings']['whitelabel_app_name']
    assert_equal '1', payload['settings']['banner_enabled']
    assert payload['assets'].key?('logo')
    assert payload['assets']['logo']['content'].present?
    assert_not payload['settings'].key?('logo')
  end

  def test_import_stellt_einstellungen_und_bilder_wieder_her
    RedmineBranding::Settings.write('whitelabel_app_name' => 'Synora')
    store_branding('logo', 'logo.svg', 'image/svg+xml')
    payload = RedmineBranding::Portable.export

    reset_branding
    result = RedmineBranding::Portable.import(payload)

    assert_equal [], result[:errors]
    assert_equal 'Synora', RedmineBranding::Settings.whitelabel_app_name
    assert RedmineBranding::Asset.new('logo').current
    assert_equal 'image/svg+xml', RedmineBranding::Asset.new('logo').current['content_type']
  end

  def test_import_aus_json_text
    payload = RedmineBranding::Portable.export.to_json

    result = RedmineBranding::Portable.import(payload)
    assert_equal 0, result[:errors].size
  end

  def test_fremde_datei_wird_abgelehnt
    assert_raises(ArgumentError) { RedmineBranding::Portable.import('{"format":99}') }
    assert_raises(JSON::ParserError) { RedmineBranding::Portable.import('kein json') }
  end

  def test_banner_level_wird_geprueft
    payload = { 'format' => 1, 'settings' => { 'banner_level' => 'boese' }, 'assets' => {} }
    RedmineBranding::Portable.import(payload)

    assert_equal 'info', RedmineBranding::Settings.read['banner_level']
  end

  def test_unbekannte_schluessel_werden_ignoriert
    payload = { 'format' => 1, 'settings' => { 'whitelabel_app_name' => 'X', 'boese' => 'y' }, 'assets' => {} }

    result = RedmineBranding::Portable.import(payload)
    assert_equal 1, result[:settings]
    assert_not RedmineBranding::Settings.read.key?('boese')
  end

  def test_kaputtes_bild_wird_gemeldet
    payload = {
      'format' => 1,
      'settings' => {},
      'assets' => { 'logo' => { 'content_type' => 'image/png', 'content' => '!!!' } }
    }

    result = RedmineBranding::Portable.import(payload)
    assert_equal 0, result[:assets]
    assert_equal 1, result[:errors].size
  end
end
