# frozen_string_literal: true

require 'digest'
require 'fileutils'
require 'nokogiri'

module RedmineBranding
  # Eine hochgeladene Datei (Logo, dunkles Logo, Favicon oder Hintergrund der
  # Anmeldeseite): liegt im Redmine-Dateiverzeichnis (files/redmine_branding),
  # damit sie mit den Anhängen gesichert wird; Beschreibung (Dateiname, Typ,
  # Prüfsumme) in den Plugin-Einstellungen.
  class Asset
    KINDS = {
      'logo' => {
        types: {
          'image/png' => 'png',
          'image/jpeg' => 'jpg',
          'image/webp' => 'webp',
          'image/gif' => 'gif',
          'image/svg+xml' => 'svg'
        },
        max_size: 2 * 1024 * 1024
      },
      # Variante für dunkle Oberflächen (prefers-color-scheme: dark)
      'logo_dark' => {
        types: {
          'image/png' => 'png',
          'image/jpeg' => 'jpg',
          'image/webp' => 'webp',
          'image/gif' => 'gif',
          'image/svg+xml' => 'svg'
        },
        max_size: 2 * 1024 * 1024
      },
      'favicon' => {
        types: {
          'image/vnd.microsoft.icon' => 'ico',
          'image/x-icon' => 'ico',
          'image/png' => 'png',
          'image/svg+xml' => 'svg',
          'image/webp' => 'webp',
          'image/avif' => 'avif'
        },
        max_size: 512 * 1024
      },
      'login_background' => {
        types: {
          'image/png' => 'png',
          'image/jpeg' => 'jpg',
          'image/webp' => 'webp',
          'image/gif' => 'gif',
          'image/svg+xml' => 'svg'
        },
        max_size: 4 * 1024 * 1024
      }
    }.freeze

    # Reihenfolge der Einstellungsseite
    UI_KINDS = %w[logo logo_dark favicon login_background].freeze

    # Beim Hochladen zu entfernende SVG-Elemente (samt Inhalt)
    UNSAFE_SVG_ELEMENTS = %w[script foreignobject iframe embed object audio video].freeze

    # Ungültiger Upload; reason ist ein Symbol für die Fehlermeldung
    class InvalidUpload < StandardError
      attr_reader :reason

      def initialize(reason)
        @reason = reason
        super(reason.to_s)
      end
    end

    attr_reader :kind

    def self.directory
      File.join(Attachment.storage_path, 'redmine_branding')
    end

    def initialize(kind)
      raise ArgumentError, "Unbekannte Art: #{kind}" unless KINDS.key?(kind.to_s)

      @kind = kind.to_s
    end

    def allowed_types
      KINDS[kind][:types]
    end

    def max_size
      KINDS[kind][:max_size]
    end

    # Beschreibung der aktuellen Datei oder nil (auch wenn die Datei fehlt)
    def current
      meta = Settings.read[kind]
      return nil unless meta.is_a?(Hash) && meta['filename'].present?
      return nil unless File.file?(path(meta))

      meta
    end

    def path(meta)
      File.join(self.class.directory, File.basename(meta['filename']))
    end

    def store!(upload)
      raise InvalidUpload, :blank unless upload.respond_to?(:read) && upload.respond_to?(:original_filename)
      raise InvalidUpload, :too_large if upload.size > max_size

      # Binär behandeln: im Textmodus gelesene Dateien tragen sonst UTF-8 als
      # Kodierung, und blank? scheitert an ungültigen Byte-Folgen
      data = upload.read.to_s.b
      raise InvalidUpload, :blank if data.empty?

      # Typ nach Inhalt (Dateiname nur als Hinweis): eine umbenannte
      # HTML-Datei wird so nicht als SVG angenommen
      content_type = Marcel::MimeType.for(StringIO.new(data), name: upload.original_filename)
      extension = allowed_types[content_type]
      raise InvalidUpload, :type unless extension

      if content_type == 'image/svg+xml'
        data = sanitize_svg(data)
        raise InvalidUpload, :type unless data
      end
      data = data.to_s.b
      raise InvalidUpload, :blank if data.empty?

      digest = Digest::SHA256.hexdigest(data)[0, 16]
      write_file(data, digest, extension)
      Settings.write(kind => { 'filename' => filename_for(digest, extension), 'content_type' => content_type, 'digest' => digest })
    end

    # Für den Import: bereits geprüfte Bytes ablegen (ohne Upload-Objekt)
    def restore!(content_type, data)
      extension = allowed_types[content_type]
      raise InvalidUpload, :type unless extension

      data = data.to_s.b
      raise InvalidUpload, :blank if data.empty?
      raise InvalidUpload, :too_large if data.bytesize > max_size

      if content_type == 'image/svg+xml'
        data = sanitize_svg(data)
        raise InvalidUpload, :type unless data
        data = data.to_s.b
        raise InvalidUpload, :blank if data.empty?
      end

      digest = Digest::SHA256.hexdigest(data)[0, 16]
      write_file(data, digest, extension)
      Settings.write(kind => { 'filename' => filename_for(digest, extension), 'content_type' => content_type, 'digest' => digest })
    end

    def remove!
      remove_files
      Settings.write(kind => nil)
    end

    private

    def filename_for(digest, extension)
      "#{kind}-#{digest}.#{extension}"
    end

    def write_file(data, digest, extension)
      FileUtils.mkdir_p(self.class.directory)
      remove_files
      File.binwrite(File.join(self.class.directory, filename_for(digest, extension)), data)
    end

    # SVG kann Skripte und Ereignis-Attribute enthalten. Sie werden schon beim
    # Hochladen entfernt; die CSP beim Ausliefern bleibt als zweite Schicht.
    # Nicht lesbares XML wird abgelehnt (nil).
    def sanitize_svg(data)
      document = Nokogiri::XML(data.to_s)
      return nil if document.root.nil?

      document.xpath('//*').each do |node|
        if UNSAFE_SVG_ELEMENTS.include?(node.name.to_s.downcase)
          node.remove
          next
        end

        node.attribute_nodes.each do |attribute|
          remove_unsafe_attribute?(attribute) && attribute.remove
        end
      end
      document.xpath('//processing-instruction()').each(&:remove)

      document.to_xml
    rescue Nokogiri::XML::SyntaxError
      nil
    end

    def remove_unsafe_attribute?(attribute)
      name = attribute.name.to_s.downcase
      value = attribute.value.to_s.strip.downcase
      return true if name.start_with?('on')

      name.end_with?('href') && (value.start_with?('javascript:') || value.start_with?('data:text/html'))
    end

    def remove_files
      Dir.glob(File.join(self.class.directory, "#{kind}-*")).each { |file| FileUtils.rm_f(file) }
    end
  end
end
