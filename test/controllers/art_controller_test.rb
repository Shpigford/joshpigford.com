require "test_helper"

class ArtControllerTest < ActionDispatch::IntegrationTest
  test "gallery and detail expose both image sources for existing Tezos art" do
    art = OwnedArt.create!(name: "Composer #16", blockchain: "tezos", token_id: "317198",
                           contract_address: "KT1KEa8z6vWXDJrVqtMrAeDVzsvxat3kHaCE",
                           image_url: "https://ipfs.io/ipfs/QmbqvoPZQbVAbqpyijGN6SRv1LBTNWLnnX97P5CTvMMEoy")
    original = "https://gateway.pinata.cloud/ipfs/QmbqvoPZQbVAbqpyijGN6SRv1LBTNWLnnX97P5CTvMMEoy"
    thumbnail = art.thumbnail_url
    assert_match %r{\A/art-previews/[a-f0-9]+\.webp\z}, thumbnail
    get thumbnail
    assert_response :success
    assert_equal "image/webp", response.media_type
    headers = { "X-Inertia" => "true", "X-Inertia-Version" => InertiaRails.configuration.version }

    get art_index_path, headers: headers
    item = response.parsed_body.dig("props", "ownedArts").find { |row| row["id"] == art.id }
    assert_equal original, item["imageUrl"]
    assert_equal thumbnail, item["thumbnailUrl"]

    get owned_art_path(art), headers: headers
    props = response.parsed_body.fetch("props")
    assert_equal original, props.dig("ownedArt", "imageUrl")
    assert_equal thumbnail, props.dig("ownedArt", "thumbnailUrl")
    assert_equal original, props.dig("meta", "og:image")
  end

  test "previews follow the content across gateways and never reuse a stale image" do
    cid = "QmbqvoPZQbVAbqpyijGN6SRv1LBTNWLnnX97P5CTvMMEoy"
    art = OwnedArt.new(blockchain: "tezos", image_url: "ipfs://#{cid}")
    preview = art.thumbnail_url
    assert_predicate preview, :present?

    art.image_url = "https://ipfs.io/ipfs/#{cid}"
    assert_equal preview, art.thumbnail_url
    art.image_url = "ipfs://#{cid}/other.png"
    assert_nil art.thumbnail_url
    assert_equal "https://gateway.pinata.cloud/ipfs/#{cid}/other.png", art.display_image_url
  end

  test "native IPFS and legacy gateways preserve file paths" do
    %w[ipfs:// https://cloudflare-ipfs.com/ipfs/].each do |prefix|
      art = OwnedArt.new(image_url: "#{prefix}cid/image.png")
      assert_equal "https://gateway.pinata.cloud/ipfs/cid/image.png", art.display_image_url
      assert_nil art.thumbnail_url
    end
  end

  test "custom images are left alone" do
    art = OwnedArt.new(blockchain: "tezos", image_url: "https://example.org/image.png")
    assert_equal art.image_url, art.display_image_url
    assert_nil art.thumbnail_url
  end
end
