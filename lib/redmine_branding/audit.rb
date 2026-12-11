# frozen_string_literal: true

require 'json'

module RedmineBranding
  # Protokoll der Änderungen an Logo, Favicon und Optionen.
  #
  # Bewusst eine JSON-Zeile je Eintrag in files/redmine_branding/audit.log
  # statt einer Datenbanktabelle: keine Migration, funktioniert unverändert in
  # Redmine 6 und 7, und die Datei wird mit den Anhängen gesichert.
  module Audit
    KEEP_LINES = 500

    module_function

    def path
      File.join(Asset.directory, 'audit.log')
    end

    def record(action, subject, user: User.current, details: nil)
      FileUtils.mkdir_p(Asset.directory)
      entry = {
        'at' => Time.now.utc.iso8601,
        'user' => user&.login,
        'action' => action.to_s,
        'subject' => subject.to_s
      }
      entry['details'] = details.to_s if details.present?
      File.open(path, 'a') { |file| file.puts(entry.to_json) }
      trim!
      entry
    rescue StandardError => e
      Rails.logger.warn("Branding audit could not be written: #{e.message}")
      nil
    end

    # Neueste zuerst
    def recent(limit = 10)
      return [] unless File.file?(path)

      entries = File.readlines(path).last(KEEP_LINES).map do |line|
        begin
          JSON.parse(line)
        rescue JSON::ParserError
          nil
        end
      end
      entries.compact.last(limit).reverse
    end

    def trim!
      return unless File.file?(path)

      lines = File.readlines(path)
      return if lines.size <= KEEP_LINES

      File.write(path, lines.last(KEEP_LINES).join)
    end
  end
end
