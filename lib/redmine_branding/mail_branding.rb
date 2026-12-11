# frozen_string_literal: true

module RedmineBranding
  # Logo und Name in der Kopfzeile der Mails.
  #
  # Redmine rendert Setting.emails_header in sein Mail-Layout. Die Einstellung
  # wird hier um das Logo ergänzt, statt sie zu überschreiben – der eigene Text
  # des Admins bleibt also erhalten.
  module MailBranding
    module_function

    def header_markup
      return '' unless Settings.mail_branding?

      logo = Asset.new('logo').current
      return '' unless logo

      image_markup(absolute_asset_url('logo', logo['digest']))
    end

    # Absolute Adresse: in einer Mail gibt es keine relative Basis
    def absolute_asset_url(kind, digest)
      host = Setting.host_name.to_s
      protocol = Setting.protocol.presence || 'https'
      root = Redmine::Utils.relative_url_root.to_s
      "#{protocol}://#{host}#{root}/branding/#{kind}?v=#{digest}"
    end

    # Textile: !url! – CommonMark: ![](url)
    def image_markup(url)
      Setting.text_formatting.to_s == 'common_mark' ? "![](#{url})" : "!#{url}!"
    end

    module SettingPatch
      def emails_header
        base = super.to_s.strip
        addition = RedmineBranding::MailBranding.header_markup
        return base if addition.blank?

        [base, addition].reject(&:blank?).join("\n\n")
      end
    end
  end
end
