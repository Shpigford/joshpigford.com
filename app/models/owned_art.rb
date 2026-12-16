class OwnedArt < ApplicationRecord
  validates :name, presence: true
  validates :token_id, presence: true
  validates :contract_address, presence: true
  validates :contract_address, uniqueness: { scope: :token_id, case_sensitive: false }
  
  scope :current, -> { where(held: true, spam: false) }
  scope :visible, -> { current.where(visible: true) }

  MEDIA_SERVICE = Rails.env.production? ? :cloudflare : Rails.application.config.active_storage.service
  has_one_attached :preview, service: MEDIA_SERVICE
  has_one_attached :original, service: MEDIA_SERVICE
  has_one_attached :video, service: MEDIA_SERVICE
  
  def to_param
    "#{id}-#{name.parameterize}"
  end
  
  # Keep the content ID independent of gateways that stop serving embedded images.
  IPFS_PREFIX = %r{\A(?:ipfs://(?:ipfs/)?|https?://(?:ipfs\.io|cloudflare-ipfs\.com)/ipfs/)}

  def display_image_url
    image_url&.sub(IPFS_PREFIX, "https://gateway.pinata.cloud/ipfs/")
  end

  def attributes_list
    return [] unless metadata.present?
    
    # Try multiple possible locations for attributes
    attrs = metadata.dig('token', 'metadata', 'attributes') ||  # Tezos format
            metadata.dig('raw', 'metadata', 'attributes') ||     # Ethereum format
            metadata.dig('metadata', 'attributes') ||
            metadata['attributes'] ||
            []
    
    # Ensure it's an array
    attrs.is_a?(Array) ? attrs : []
  end
end
