# frozen_string_literal: true

# Dateien öffentlich (auch auf der Anmeldeseite), Einstellungen nur für
# Benutzer mit der Berechtigung :manage_branding
kinds = /logo|logo_dark|favicon|login_background/

# JSON-Schnittstelle (Format json für die API-Anmeldung per Schlüssel)
get 'branding', to: 'branding_api#show', as: 'branding_api', defaults: { format: 'json' }
get 'branding/export', to: 'branding_api#export', as: 'branding_api_export', defaults: { format: 'json' }
post 'branding/import', to: 'branding_api#import', as: 'branding_api_import', defaults: { format: 'json' }

get 'branding/manifest', to: 'branding_assets#manifest', as: 'branding_manifest'
get 'branding/:kind', to: 'branding_assets#show', as: 'branding_asset', constraints: { kind: kinds }

get 'admin/branding', to: 'branding_settings#show', as: 'branding_settings'
post 'admin/branding/options', to: 'branding_settings#update_options', as: 'branding_settings_options'
get 'admin/branding/export', to: 'branding_settings#export', as: 'branding_settings_export'
post 'admin/branding/import', to: 'branding_settings#import', as: 'branding_settings_import'
post 'admin/branding/:kind', to: 'branding_settings#upload', as: 'branding_settings_asset', constraints: { kind: kinds }
delete 'admin/branding/:kind', to: 'branding_settings#remove', constraints: { kind: kinds }
