module Nft
  class Media
    IMAGE_TYPES = %w[image/png image/jpeg image/gif image/webp image/avif].freeze
    VIDEO_TYPES = %w[video/mp4 video/webm].freeze
    SOURCES = %w[
      https://assets.objkt.media/file/assets-003/
      https://gateway.pinata.cloud/ipfs/
      https://nft-cdn.alchemy.com/
      https://nft2-cdn.alchemy.com/
      https://res.cloudinary.com/alchemyapi/
    ].freeze

    # Resolve storage only on upload. Loading the model must never initialize S3.
    def self.storage_service(env: ENV, production: Rails.env.production?)
      return Rails.application.config.active_storage.service.to_s unless production

      %w[CLOUDFLARE_ACCOUNT_ID CLOUDFLARE_ACCESS_KEY_ID CLOUDFLARE_SECRET_ACCESS_KEY CLOUDFLARE_BUCKET].each do |key|
        raise ArgumentError, "Missing #{key} for NFT uploads" if env[key].blank?
      end
      "cloudflare"
    end

    def initialize(art, service: self.class.storage_service)
      @art = art
      @service = service
    end

    def preview
      return if @art.image_url.blank?

      url = if @art.blockchain == "tezos"
        "https://assets.objkt.media/file/assets-003/#{@art.contract_address}/#{@art.token_id}/thumb400"
      else
        @art.metadata&.dig("image", "thumbnailUrl")
      end
      cache(@art.preview, url, @art.display_image_url, IMAGE_TYPES, 3.megabytes)
    end

    def original
      url = @art.display_image_url
      if @art.metadata&.dig("image", "contentType") == "image/svg+xml"
        url = @art.metadata&.dig("image", "pngUrl")
      end
      cache(@art.original, url, @art.display_image_url, IMAGE_TYPES, 32.megabytes)
    end

    def video
      cache(@art.video, @art.animation_url, @art.animation_url, VIDEO_TYPES, 50.megabytes)
    end

    private

    def cache(attachment, url, source, types, limit)
      return if url.blank? || source.blank?
      return if attachment.attached? && attachment.blob.metadata["source"] == source

      # Never fetch arbitrary URLs from token metadata or follow redirects.
      return unless url.start_with?(*SOURCES)

      bytes = download(url, limit)
      type = Marcel::MimeType.for(StringIO.new(bytes))
      raise "Unexpected media type #{type}" unless types.include?(type)

      blob = ActiveStorage::Blob.create_and_upload!(
        io: StringIO.new(bytes), filename: "art-#{@art.id}.#{type.split('/').last}",
        content_type: type, identify: false, metadata: { source: source, analyzed: true },
        service_name: @service
      )
      attachment.attach(blob)
    end

    def download(url, limit)
      bytes = +"".b
      response = Faraday.get(url) do |request|
        request.options.open_timeout = 5
        request.options.timeout = 30
        request.options.on_data = proc do |chunk, size|
          raise "Media too large" if size > limit
          bytes << chunk
        end
      end
      raise "Media HTTP #{response.status}" unless response.success?

      bytes
    end
  end
end
