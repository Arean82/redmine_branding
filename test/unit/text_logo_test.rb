# frozen_string_literal: true

require File.expand_path('../test_helper', __dir__)

class TextLogoTest < ActiveSupport::TestCase
  include RedmineBranding::TestHelper

  def setup
    reset_branding
  end

  def teardown
    reset_branding
  end

  def test_ohne_bild_und_ohne_text_ist_kein_textlogo_aktiv
    assert_not RedmineBranding::TextLogo.active?
  end

  def test_textlogo_bei_art_text
    RedmineBranding::Settings.write('logo_type' => 'text')
    assert RedmineBranding::TextLogo.active?
  end

  def test_textlogo_als_rueckfall_ohne_bild
    RedmineBranding::Settings.write('logo_text' => 'Firma')
    assert RedmineBranding::TextLogo.active?
  end

  def test_bild_verhindert_den_rueckfall
    store_branding('logo')
    RedmineBranding::Settings.write('logo_text' => 'Firma')

    assert_not RedmineBranding::TextLogo.active?
  end

  def test_text_und_erster_buchstabe
    RedmineBranding::Settings.write('logo_text' => 'Synora')

    assert_equal 'Synora', RedmineBranding::TextLogo.text
    assert_equal 'S', RedmineBranding::TextLogo.first_letter
    assert_equal 'ynora', RedmineBranding::TextLogo.rest
  end

  def test_text_faellt_auf_app_namen_zurueck
    RedmineBranding::Settings.write('whitelabel_app_name' => 'Synora Workspace')
    assert_equal 'Synora Workspace', RedmineBranding::TextLogo.text

    RedmineBranding::Settings.write('whitelabel_app_name' => '')
    assert_equal Setting.app_title.to_s, RedmineBranding::TextLogo.text
  end

  def test_farben_nur_als_hex
    RedmineBranding::Settings.write('logo_text_color' => '#1e293b', 'logo_first_letter_color' => 'rot')

    assert_equal '#1e293b', RedmineBranding::TextLogo.text_color
    assert_equal '#1e293b', RedmineBranding::TextLogo.first_letter_color
  end

  def test_erste_buchstabe_farbe_schlaegt_textfarbe
    RedmineBranding::Settings.write('logo_text_color' => '#1e293b', 'logo_first_letter_color' => '#dc2626')

    assert_equal '#dc2626', RedmineBranding::TextLogo.first_letter_color
  end
end
