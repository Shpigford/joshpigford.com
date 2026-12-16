namespace :nft do
  desc "Generate missing Tezos previews for public/art-previews before deployment"
  task previews: :environment do
    require "vips"

    Rails.public_path.join("art-previews").mkpath
    OwnedArt.visible.where(blockchain: "tezos").find_each do |art|
      next unless art.preview_path

      path = Rails.public_path.join(art.preview_path)
      next if path.file?

      url = "https://assets.objkt.media/file/assets-003/#{art.contract_address}/#{art.token_id}/thumb400"
      response = Faraday.get(url)
      raise "Failed to fetch #{art.name} (HTTP #{response.status})" unless response.success?

      image = Vips::Image.new_from_buffer(response.body, "")
      path.binwrite(image.write_to_buffer(".webp", Q: 85, strip: true))
    end
  end
end
