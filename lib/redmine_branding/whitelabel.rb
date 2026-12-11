# frozen_string_literal: true

module RedmineBranding
  # White-Label-Name der Installation.
  #
  # Er ersetzt Redmines app_title serverseitig. Damit tragen <title>,
  # Kopfzeile, Feeds und Mails den eigenen Namen – auch bei einer
  # XHR-Navigation (das bisherige Skript schrieb nur beim ersten Aufbau in
  # document.title, jede nachgeladene Seite setzte "Redmine" zurück).
  #
  # Ohne eigenen Namen bleibt app_title unverändert. Nebenwirkung: im Feld
  # "App-Titel" unter Administration → Einstellungen → Allgemein steht der
  # aktive Name; wird die Seite dort unverändert gespeichert, schreibt Redmine
  # ihn in die Einstellung selbst.
  module Whitelabel
    module_function

    def app_name
      Settings.whitelabel_app_name
    end

    def enabled?
      app_name.present?
    end

    module SettingPatch
      def app_title
        name = Whitelabel.app_name
        name.present? ? name : super
      end
    end
  end
end
