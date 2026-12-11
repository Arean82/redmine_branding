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

  def test_config_liefert_alle_eintraege_mit_adresse
    config = RedmineBranding::HelpMenu.config
    assert_equal 4, config.size
    assert_equal %w[redmine.org/guide /help/wiki_syntax /wiki/Changelog /wiki/Security_Advisories],
                 config.map { |item| item['match'] }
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

  def test_config_liest_standardwerte
    config = RedmineBranding::HelpMenu.config

    guide = config.find { |item| item['match'] == 'redmine.org/guide' }
    assert_equal false, guide['show']
    assert_equal '', guide['url']

    macros = config.find { |item| item['match'] == '/help/wiki_syntax' }
    assert_equal true, macros['show']
    assert_equal 'Wiki Macros', macros['label']
  end

  def test_title_for_url_key
    assert_equal :help_branding_macros, RedmineBranding::HelpMenu.title_for_url_key('help_macros_url')
    assert_nil RedmineBranding::HelpMenu.title_for_url_key('unbekannt')
  end
end
