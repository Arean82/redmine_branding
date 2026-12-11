# frozen_string_literal: true

module RedmineBranding
  # Eigenes CSS steht in einem <style>-Block. Ein "</" darin würde den Block
  # beenden – der Rest wäre echtes HTML und könnte ein Skript einschleusen.
  # Nur diese Zeichenfolge wird entfernt, alles andere bleibt unverändert.
  #
  # Verweise nach außen (url(http…) und @import) werden nur auf Wunsch
  # stehen gelassen: über sie ließe sich ein Besucher zu einem fremden Server
  # verfolgen.
  module Sanitizer
    EXTERNAL_PREFIXES = %w[http:// https:// //].freeze

    module_function

    def css(value, allow_external: false)
      css = value.to_s.gsub('</', '').gsub('<!--', '')
      allow_external ? css : without_external_references(css)
    end

    # HTML des eigenen Footers. Rails' sanitize entfernt ein <script>-Element,
    # behält aber dessen Text ("alert(1)" stünde dann sichtbar im Fuß). Deshalb
    # zuerst unsichere Elemente samt Inhalt entfernen; die Attribute filtert
    # danach sanitize in der Ansicht.
    def html(value)
      Loofah.html5_fragment(value.to_s).scrub!(:prune).to_s
    end

    def without_external_references(css)
      drop_imports(without_external_urls(css))
    end

    # url(…) mit http(s):// oder // entfernen, alle anderen unverändert lassen
    def without_external_urls(css)
      result = +''
      rest = css.to_s
      while (start = rest.index('url('))
        result << rest[0...start]
        rest = rest[(start + 4)..].to_s
        closing = rest.index(')')
        if closing.nil?
          result << 'url('
          break
        end

        target = unquote(rest[0...closing])
        result << "url(#{rest[0..closing]}" unless external?(target)
        rest = rest[(closing + 1)..].to_s
      end
      result << rest
      result
    end

    def drop_imports(css)
      css.each_line.reject { |line| line.lstrip.start_with?('@import') }.join
    end

    def unquote(value)
      value.to_s.strip.delete_prefix('"').delete_suffix('"').delete_prefix("'").delete_suffix("'").strip
    end

    def external?(target)
      EXTERNAL_PREFIXES.any? { |prefix| target.start_with?(prefix) }
    end
  end
end
