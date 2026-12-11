# frozen_string_literal: true

module RedmineBranding
  # Blendet Menüpunkte beim Rendern aus, ohne den gemeinsamen Menübaum zu
  # verändern (der gilt für alle Anfragen):
  #   Administration → Informationen   (hide_admin_info)
  #   Hilfe (?) im Kopf                (hide_help_menu)
  module MenuPatch
    def menu_items_for(menu, project = nil, &block)
      return super unless block

      menu_name = menu.to_s
      skip = hidden_item(menu_name)
      return super if skip.nil?

      super(menu, project) { |node| block.call(node) unless node.name.to_s == skip }
    end

    private

    def hidden_item(menu_name)
      if menu_name == 'admin_menu'
        'info' if Settings.hide_admin_info?
      elsif menu_name == 'top_menu'
        'help' if help_hidden?
      end
    end

    # Ausblenden des (?)-Eintrags: ganz oder – bei angepasstem Menü – über den
    # Schalter "Anzeigen" der Anleitung.
    def help_hidden?
      return true if Settings.hide_help_menu?
      return false unless Settings.rebrand_help_menu?

      !Settings.enabled?('help_guide_enabled')
    end
  end
end
