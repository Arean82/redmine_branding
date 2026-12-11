# frozen_string_literal: true

require File.expand_path('../test_helper', __dir__)

class SettingsTest < ActiveSupport::TestCase
  include RedmineBranding::TestHelper

  def setup
    reset_branding
  end

  def teardown
    reset_branding
  end

  def test_schalter_ist_nur_bei_eins_an
    assert_not RedmineBranding::Settings.enabled?('banner_enabled')

    RedmineBranding::Settings.write('banner_enabled' => '1')
    assert RedmineBranding::Settings.enabled?('banner_enabled')

    RedmineBranding::Settings.write('banner_enabled' => 'ja')
    assert_not RedmineBranding::Settings.enabled?('banner_enabled')
  end

  def test_ganze_zahl_wird_begrenzt
    RedmineBranding::Settings.write('logo_max_height' => '5000')
    assert_equal 200, RedmineBranding::Settings.integer('logo_max_height')

    RedmineBranding::Settings.write('logo_max_height' => '2')
    assert_equal 8, RedmineBranding::Settings.integer('logo_max_height')
  end

  def test_ungueltige_zahl_nimmt_den_standard
    RedmineBranding::Settings.write('logo_max_width' => 'breit')
    assert_equal 160, RedmineBranding::Settings.integer('logo_max_width')
  end

  def test_logo_boxen
    assert_equal({ height: 32, width: 160 }, RedmineBranding::Settings.logo_box)
    assert_equal({ height: 80, width: 240 }, RedmineBranding::Settings.login_logo_box)
  end

  def test_text_wird_getrimmt
    RedmineBranding::Settings.write('whitelabel_app_name' => "  Synora  ")
    assert_equal 'Synora', RedmineBranding::Settings.whitelabel_app_name
  end

  def test_banner_braucht_text
    RedmineBranding::Settings.write('banner_enabled' => '1', 'banner_text' => '')
    assert_not RedmineBranding::Settings.banner?

    RedmineBranding::Settings.write('banner_text' => 'Wartung')
    assert RedmineBranding::Settings.banner?
  end
end
