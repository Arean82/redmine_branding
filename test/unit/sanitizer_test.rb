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

  def test_externe_adressen_werden_entfernt
    css = '.a { background: url(https://cdn.example.com/x.png); } .b { background: url(/local.png); }'

    result = RedmineBranding::Sanitizer.css(css)
    assert_not_includes result, 'cdn.example.com'
    assert_includes result, 'url(/local.png)'
  end

  def test_protokoll_relative_adresse_gilt_als_extern
    assert_not_includes RedmineBranding::Sanitizer.css('.a { background: url("//cdn.example.com/x.png"); }'),
                        'cdn.example.com'
  end

  def test_import_wird_entfernt
    css = "@import url(https://fonts.example.com/x.css);\nbody { color: red; }"

    result = RedmineBranding::Sanitizer.css(css)
    assert_not_includes result, '@import'
    assert_includes result, 'color: red'
  end

  def test_externe_adressen_bleiben_auf_wunsch
    css = '.a { background: url(https://cdn.example.com/x.png); }'

    assert_includes RedmineBranding::Sanitizer.css(css, allow_external: true), 'cdn.example.com'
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
