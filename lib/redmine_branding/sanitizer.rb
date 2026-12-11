# frozen_string_literal: true

module RedmineBranding
  # Eigenes CSS steht in einem <style>-Block. Ein "</" darin würde den Block
  # beenden – der Rest wäre echtes HTML und könnte ein Skript einschleusen.
  # Nur diese Zeichenfolge wird entfernt, alles andere bleibt unverändert.
  module Sanitizer
    module_function

    def css(value)
      value.to_s.gsub('</', '').gsub('<!--', '')
    end

    # HTML des eigenen Footers. Rails' sanitize entfernt ein <script>-Element,
    # behält aber dessen Text ("alert(1)" stünde dann sichtbar im Fuß). Deshalb
    # zuerst unsichere Elemente samt Inhalt entfernen; die Attribute filtert
    # danach sanitize in der Ansicht.
    def html(value)
      Loofah.html5_fragment(value.to_s).scrub!(:prune).to_s
    end
  end
end
