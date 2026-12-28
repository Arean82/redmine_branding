# frozen_string_literal: true

module RedmineBranding
  # Hilfe-Menü (?) in der Kopfzeile.
  #
  # Redmine 6 und 7 haben dort genau einen Eintrag (:help) mit dem Ziel
  # Redmine::Info.help_url. Er wird beim Plugin-Start neu gesetzt: Adresse und
  # Beschriftung kommen dann aus den Einstellungen, das Ausblenden geschieht
  # serverseitig. Die alten Zusatzeinträge (Macros, Changelog, Sicherheit)
  # gibt es nur noch in Themes; für sie bleibt der kleine Skriptblock.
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

    # Dynamically return only the entries available in the current Redmine
    # installation (Guide is always in core; Macros/Changelog/Security require
    # additionals or a plugin providing AdditionalsMenuHelper).
    def available_entries
      return ENTRIES if Redmine::Plugin.installed?(:additionals) || defined?(AdditionalsMenuHelper)

      ENTRIES.first(1)
    end

    # Zusatzeinträge, die nur per Skript erreichbar sind (Themes, ältere
    # Fassungen) – ohne den Kern-Eintrag, den die Menü-Klasse übernimmt.
    def config
      state = Settings.read
      ENTRIES.drop(1).map do |entry|
        {
          'match' => entry[:match],
          'show' => state[entry[:enabled_key]].to_s == '1',
          'label' => state[entry[:label_key]].to_s.strip,
          'url' => state[entry[:url_key]].to_s.strip
        }
      end
    end

    # Eigene Beschriftung des Kern-Eintrags oder nil (dann gilt Redmines Text)
    def label
      custom = Settings.text('help_custom_guide_label')
      Settings.rebrand_help_menu? && custom.present? ? custom : nil
    end

    # Eigene Adresse des Kern-Eintrags oder nil (dann gilt Redmines Adresse)
    def custom_url
      custom = Settings.text('help_custom_guide_url')
      Settings.rebrand_help_menu? && LogoLink.valid_url?(custom) ? custom : nil
    end

    # Bezeichnung des Eintrags, dessen Adresse gespeichert werden soll
    def title_for_url_key(url_key)
      entry = ENTRIES.find { |candidate| candidate[:url_key] == url_key }
      entry && entry[:title]
    end
  end
end
