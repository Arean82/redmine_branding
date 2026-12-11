# frozen_string_literal: true

module RedmineBranding
  # "Administration → Informationen" aus dem Menü nehmen.
  #
  # Bisher versteckte eine CSS-Regel nur den Link im Browser; er blieb im HTML
  # (und damit für jedes Skript oder Werkzeug sichtbar). Hier wird der
  # Menüknoten beim Rendern übersprungen, ohne den gemeinsamen Menübaum zu
  # verändern – der gilt für alle Anfragen.
  module AdminMenuPatch
    def menu_items_for(menu, project = nil, &block)
      return super unless block && Settings.hide_admin_info? && menu.to_s == 'admin_menu'

      super(menu, project) do |node|
        block.call(node) unless node.name.to_s == 'info'
      end
    end
  end
end
