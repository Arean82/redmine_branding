# frozen_string_literal: true

module RedmineBranding
  # Text-Logo als Ersatz, wenn kein Bild hinterlegt ist oder der Text gewählt
  # wurde. Der Text kommt aus der Einstellung, sonst aus dem White-Label-Namen,
  # sonst aus Redmines App-Titel.
  module TextLogo
    HEX_COLOR = /\A#\h{3}(\h{3})?\z/

    module_function

    # Text statt Bild: ausdrücklich gewählt oder – bei fehlendem Bild – ein
    # eingetragener Text. Ohne beides bleibt der Kopf unverändert (Redmine
    # zeigt dort ohnehin den Seitentitel).
    def active?
      return true if Settings.logo_type == 'text'

      Asset.new('logo').current.nil? && Settings.logo_text.present?
    end

    def text
      explicit = Settings.logo_text
      return explicit if explicit.present?

      name = Settings.whitelabel_app_name
      name.present? ? name : Setting.app_title.to_s
    end

    def first_letter
      text[0].to_s
    end

    def rest
      text[1..].to_s
    end

    def text_color
      color(Settings.logo_text_color)
    end

    def first_letter_color
      color(Settings.logo_first_letter_color).presence || text_color
    end

    # Nur gültige Farbwerte dürfen in das style-Attribut
    def color(value)
      value = value.to_s.strip
      value.match?(HEX_COLOR) ? value : ''
    end
  end
end
