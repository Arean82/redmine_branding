# frozen_string_literal: true

require File.expand_path('../test_helper', __dir__)

class SanitizerTest < ActiveSupport::TestCase
  def test_css_verliert_schliessende_tags
    css = 'a { color: red; } </style><script>alert(1)</script>'

    assert_equal 'a { color: red; } style><script>alert(1)script>',
                 RedmineBranding::Sanitizer.css(css)
  end

  def test_css_verliert_html_kommentar_start
    assert_equal 'a { color: red; } ', RedmineBranding::Sanitizer.css('a { color: red; } <!--')
  end

  def test_css_bleibt_sonst_unveraendert
    css = '.branding-logo img { height: 1.5em; } .x > .y { color: #1e293b; }'

    assert_equal css, RedmineBranding::Sanitizer.css(css)
  end

  def test_nil_wird_zu_leerem_text
    assert_equal '', RedmineBranding::Sanitizer.css(nil)
  end

  def test_html_entfernt_skript_samt_inhalt
    html = 'Powered by <b>Synora</b><script>alert(1)</script><style>body{}</style>'

    assert_equal 'Powered by <b>Synora</b>', RedmineBranding::Sanitizer.html(html)
  end

  def test_html_behaelt_einfaches_markup
    html = '<p>Powered by <b>Synora</b> &copy; 2026 <a href="https://example.com">Link</a></p>'

    assert_includes RedmineBranding::Sanitizer.html(html), '<b>Synora</b>'
    assert_includes RedmineBranding::Sanitizer.html(html), '<a href="https://example.com">Link</a>'
  end

  def test_html_nil_ergibt_leeren_text
    assert_equal '', RedmineBranding::Sanitizer.html(nil)
  end
end
