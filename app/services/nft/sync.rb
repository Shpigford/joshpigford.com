module Nft
  class Sync
    PAGE_SIZE = 100

    def initialize(chain, env: ENV)
      @chain = chain
      @env = env
    end

    def call
      # Finish pagination before changing any holdings. A failed page isn't a sale.
      items = case @chain
      when "ethereum" then ethereum
      when "tezos" then tezos
      else raise ArgumentError, "Unknown chain"
      end
      scope = OwnedArt.where(blockchain: @chain)
      OwnedArt.transaction do
        ids = items.map do |attributes|
          address = attributes.fetch(:contract_address)
          token_id = attributes.fetch(:token_id)
          raise "Missing token identity" if address.blank? || token_id.blank?

          matches = scope.where(token_id: token_id)
          art = if @chain == "ethereum"
            matches.find_by("LOWER(contract_address) = ?", address.downcase)
          else
            matches.find_by(contract_address: address)
          end
          art ||= scope.new
          # Don't take over entries added by hand.
          next art.id if art.persisted? && art.last_synced_at.nil?

          # A metadata outage must not discard the last working image.
          attributes.delete(:image_url) if attributes[:image_url].blank?
          art.update!(attributes.merge(held: true, last_synced_at: Time.current))
          art.id
        end
        raise "Duplicate holdings in #{@chain} response" unless ids.uniq.size == ids.size

        scope.where.not(last_synced_at: nil).where.not(id: ids).update_all(held: false)
      end
      items.size
    end

    private

    def setting(key)
      @env.fetch(key).presence || raise(ArgumentError, "Missing #{key}")
    end

    def fetch(url, params)
      response = Faraday.get(url, params) do |request|
        request.options.timeout = 30
        request.options.open_timeout = 5
      end
      raise "#{@chain} returned HTTP #{response.status}" unless response.success?

      JSON.parse(response.body)
    end

    def ethereum
      url = "https://eth-mainnet.g.alchemy.com/nft/v3/#{setting('ALCHEMY_API_KEY')}/getNFTsForOwner"
      params = { owner: setting("NFT_CONTRACT_ADDRESS"), withMetadata: true, pageSize: PAGE_SIZE }
      tokens = []
      cursors = Set.new
      expected = nil
      loop do
        page = fetch(url, params)
        expected ||= page.fetch("totalCount")
        tokens.concat(page.fetch("ownedNfts"))
        cursor = page["pageKey"]
        break if cursor.blank?
        raise "Repeated Alchemy cursor" unless cursors.add?(cursor)

        params[:pageKey] = cursor
      end
      raise "Incomplete Alchemy inventory" unless tokens.size == expected

      tokens.map do |item|
        contract = item.fetch("contract")
        collection = item["collection"] || {}
        marketplace = contract["openSeaMetadata"] || {}
        animation = item["animation"] || {}
        video = animation["contentType"].to_s.start_with?("video/")
        {
          contract_address: contract.fetch("address"), token_id: item.fetch("tokenId"),
          spam: contract["isSpam"] == true, name: item["name"].presence || item["title"].presence || "Unknown NFT",
          token_type: item["tokenType"], contract_name: contract["name"], description: item["description"],
          collection_name: collection["name"] || marketplace["collectionName"],
          collection_slug: collection["slug"] || marketplace["collectionSlug"],
          external_url: collection["externalUrl"] || marketplace["externalUrl"],
          image_url: item.dig("image", "cachedUrl") || item.dig("image", "originalUrl"),
          animation_url: video ? animation["cachedUrl"] || animation["originalUrl"] : nil,
          metadata: item
        }
      end
    end

    def tezos
      url = "https://api.tzkt.io/v1/tokens/balances"
      params = { account: setting("TEZOS_CONTRACT_ADDRESS"), "token.standard": "fa2", "balance.ne": "0" }
      expected = fetch("#{url}/count", params)
      balances = []
      while balances.size < expected
        page = fetch(url, params.merge(limit: PAGE_SIZE, offset: balances.size))
        balances.concat(page)
        break if page.size < PAGE_SIZE
      end
      raise "Incomplete TzKT inventory" unless balances.size == expected

      balances.filter_map do |item|
        token = item.fetch("token")
        data = token["metadata"] || {}
        next if data["decimals"].to_i.positive?

        contract = token.fetch("contract")
        {
          contract_address: contract.fetch("address"), token_id: token.fetch("tokenId"),
          name: data["name"].presence || "Tezos NFT ##{token['tokenId']}",
          token_type: "FA2", contract_name: contract["alias"] || contract["address"],
          collection_name: data["symbol"] || contract["alias"], description: data["description"],
          image_url: data["displayUri"] || data["thumbnailUri"] || data["artifactUri"],
          external_url: data["externalUrl"], metadata: item
        }
      end
    end
  end
end
