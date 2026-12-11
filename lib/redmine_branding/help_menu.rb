# frozen_string_literal: true

module RedmineBranding
  # Aufbau des Hilfe-Menüs im Fuß jeder Seite.
  #
  # Die Zuordnung erfolgt über die Adresse, nicht über die Beschriftung:
  # Redmine 7 hat nur einen Help-Link (redmine.org/guide), Themes und ältere
  # Fassungen haben weitere Einträge. Eine Suche nach englischem Text traf in
  # einer deutschen Oberfläche keinen einzigen Eintrag.
  module HelpMenu
    # Ein Eintrag: Adressbestandteil, Übersetzung der Bezeichnung, Schlüssel
    # für Schalter, Beschriftung und Adresse
    ENTRIES = [
      {
        match: 'redmine.org/guide',
        title: :help_branding_guide,
        enabled_key: 'help_guide_enabled',
        label_key: 'help_custom_guide_label',
        url_key: 'help_custom_guide_url',
        url_placeholder: :text_branding_help_guide_url_placeholder
      },
      {
        match: '/help/wiki_syntax',
        title: :help_branding_macros,
        enabled_key: 'help_macros_enabled',
        label_key: 'help_macros_label',
        url_key: 'help_macros_url',
        url_placeholder: :text_branding_help_macros_url_placeholder
      },
      {
        match: '/wiki/Changelog',
        title: :help_branding_changelog,
        enabled_key: 'help_changelog_enabled',
        label_key: 'help_changelog_label',
        url_key: 'help_changelog_url',
        url_placeholder: :text_branding_help_changelog_url_placeholder
      },
      {
        match: '/wiki/Security_Advisories',
        title: :help_branding_security,
        enabled_key: 'help_security_enabled',
        label_key: 'help_security_label',
        url_key: 'help_security_url',
        url_placeholder: :text_branding_help_security_url_placeholder
      }
    ].freeze

    module_function

    # [{ 'match' => …, 'show' => true/false, 'label' => …, 'url' => … }, …]
    def config
      state = Settings.read
      ENTRIES.map do |entry|
        {
          'match' => entry[:match],
          'show' => state[entry[:enabled_key]].to_s == '1',
          'label' => state[entry[:label_key]].to_s.strip,
          'url' => state[entry[:url_key]].to_s.strip
        }
      end
    end

    # Bezeichnung des Eintrags, dessen Adresse gespeichert werden soll
    def title_for_url_key(url_key)
      entry = ENTRIES.find { |candidate| candidate[:url_key] == url_key }
      entry && entry[:title]
    end
  end
end
