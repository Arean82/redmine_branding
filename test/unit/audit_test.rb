# frozen_string_literal: true

require File.expand_path('../test_helper', __dir__)

class AuditTest < ActiveSupport::TestCase
  include RedmineBranding::TestHelper

  def setup
    reset_branding
  end

  def teardown
    reset_branding
  end

  def test_leeres_protokoll
    assert_equal [], RedmineBranding::Audit.recent
  end

  def test_eintrag_enthaelt_benutzer_und_aktion
    RedmineBranding::Audit.record('upload', 'logo', user: User.find(1), details: 'logo.png')

    entry = RedmineBranding::Audit.recent.first
    assert_equal 'upload', entry['action']
    assert_equal 'logo', entry['subject']
    assert_equal 'admin', entry['user']
    assert_equal 'logo.png', entry['details']
    assert entry['at'].present?
  end

  def test_neueste_zuerst_und_begrenzt
    5.times { |i| RedmineBranding::Audit.record('update', "options#{i}") }

    entries = RedmineBranding::Audit.recent(3)
    assert_equal 3, entries.size
    assert_equal 'options4', entries.first['subject']
  end
end
