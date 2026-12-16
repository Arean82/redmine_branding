# frozen_string_literal: true

require 'json'

# JSON-Schnittstelle des Plugins (Format json, siehe config/routes.rb).
#
#   GET  /branding.json         public: Name, Farben, Logo-Adressen
#   GET  /branding/export.json  API-Schlüssel mit :manage_branding
#   POST /branding/import.json  API-Schlüssel mit :manage_branding
#
# Export und Import sind dasselbe Format wie die JSON-Datei auf der
# Einstellungsseite (RedmineBranding::Portable).
class BrandingApiController < ApplicationController
  accept_api_auth :show, :export, :import

  # Die Beschreibung ist öffentlich – dieselben Angaben stehen in jeder Seite
  # im <head>, auch auf der Anmeldeseite.
  skip_before_action :check_if_login_required, only: :show
  skip_before_action :check_password_change, :check_twofa_activation, only: :show

  before_action :require_login, only: %i[export import]
  before_action :authorize_branding, only: %i[export import]

  def show
    render json: RedmineBranding::ApiPayload.build(self)
  end

  def export
    RedmineBranding::Audit.record('api_export', 'options')
    render json: RedmineBranding::Portable.export
  end

  def import
    result = RedmineBranding::Portable.import(import_payload)
    RedmineBranding::Audit.record('api_import', 'options',
                                  details: "settings=#{result[:settings]} assets=#{result[:assets]}")
    render json: {
      imported: { settings: result[:settings], assets: result[:assets] },
      errors: result[:errors]
    }
  rescue JSON::ParserError, ArgumentError
    render json: { errors: [l(:error_branding_import_format)] }, status: :unprocessable_entity
  end

  private

  # JSON-Körper (der Export ist selbst der Import), sonst die Parameter
  def import_payload
    body = request.raw_post.to_s
    return JSON.parse(body) if body.present?

    params.to_unsafe_h.slice('format', 'settings', 'assets')
  end

  def authorize_branding
    allowed = User.current.allowed_to?({ controller: 'branding_settings', action: 'show' }, nil, global: true)
    return true if allowed

    render json: { errors: [l(:error_branding_api_forbidden)] }, status: :forbidden
    false
  end
end
