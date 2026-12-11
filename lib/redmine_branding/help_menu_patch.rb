# frozen_string_literal: true

module RedmineBranding
  # Hilfe-Eintrag im Kopf, serverseitig.
  #
  # Ein erneutes menu.push beim Plugin-Start hält nicht: Redmines
  # Preparation.prepare baut den Menübaum beim Boot danach noch einmal auf.
  # Deshalb werden die Stellen gepatcht, aus denen der Eintrag entsteht:
  # Beschriftung und Ziel (MenuItem) sowie Sichtbarkeit (MenuPatch, siehe
  # menu_patch.rb).
  module HelpMenuPatch
    module MenuItemPatch
      def caption(project = nil)
        label = name.to_s == 'help' && RedmineBranding::HelpMenu.label
        label || super
      end

      def url
        custom = name.to_s == 'help' && RedmineBranding::HelpMenu.custom_url
        custom || super
      end
    end
  end
end
