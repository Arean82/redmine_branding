# frozen_string_literal: true

require File.expand_path('../test_helper', __dir__)

class HelpMenuTest < ActiveSupport::TestCase
  include RedmineBranding::TestHelper

  def setup
    reset_branding
  end

  def teardown
    reset_branding
  end

  def test_config_liefert_die_zusatzeintraege
    config = RedmineBranding::HelpMenu.config

    assert_equal %w[/help/wiki_syntax /wiki/Changelog /wiki/Security_Advisories],
                 config.map { |item| item['match'] }
  end

  def test_config_liest_standardwerte
    macros = RedmineBranding::HelpMenu.config.find { |item| item['match'] == '/help/wiki_syntax' }

    assert_equal false, macros['show']
    assert_equal 'Wiki Macros', macros['label']
  end

  def test_config_liest_einstellungen
    RedmineBranding::Settings.write(
      'help_macros_enabled' => '1',
      'help_macros_label' => ' Wiki ',
      'help_macros_url' => '/help/wiki_syntax_detailed'
    )

    entry = RedmineBranding::HelpMenu.config.find { |item| item['match'] == '/help/wiki_syntax' }
    assert_equal true, entry['show']
    assert_equal 'Wiki', entry['label']
    assert_equal '/help/wiki_syntax_detailed', entry['url']
  end

  def test_ohne_anpassung_gelten_redmines_werte
    assert_nil RedmineBranding::HelpMenu.label
    assert_nil RedmineBranding::HelpMenu.custom_url
  end

  def test_angepasste_beschriftung_und_adresse
    RedmineBranding::Settings.write('rebrand_help_menu' => '1',
                                    'help_custom_guide_label' => 'Handbuch',
                                    'help_custom_guide_url' => 'https://docs.example.com')

    assert_equal 'Handbuch', RedmineBranding::HelpMenu.label
    assert_equal 'https://docs.example.com', RedmineBranding::HelpMenu.custom_url
  end

  def test_ungueltige_adresse_gilt_nicht
    RedmineBranding::Settings.write('rebrand_help_menu' => '1',
                                    'help_custom_guide_url' => 'javascript:alert(1)')

    assert_nil RedmineBranding::HelpMenu.custom_url
  end

  def test_anpassung_braucht_den_schalter
    RedmineBranding::Settings.write('rebrand_help_menu' => '0',
                                    'help_custom_guide_label' => 'Handbuch',
                                    'help_custom_guide_url' => 'https://docs.example.com')

    assert_nil RedmineBranding::HelpMenu.label
    assert_nil RedmineBranding::HelpMenu.custom_url
  end

  def test_title_for_url_key
    assert_equal :help_branding_macros, RedmineBranding::HelpMenu.title_for_url_key('help_macros_url')
    assert_nil RedmineBranding::HelpMenu.title_for_url_key('unbekannt')
  end
end
