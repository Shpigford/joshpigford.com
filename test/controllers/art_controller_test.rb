require "test_helper"
require "minitest/mock"

class ArtControllerTest < ActionDispatch::IntegrationTest
  setup do
    @art = OwnedArt.create!(name: "Composer #16", blockchain: "tezos", token_id: "317198",
                            contract_address: "KT1KEa8z6vWXDJrVqtMrAeDVzsvxat3kHaCE",
                            image_url: "https://ipfs.io/ipfs/cid/image.png")
    @headers = { "X-Inertia" => "true", "X-Inertia-Version" => InertiaRails.configuration.version }
  end

  test "gallery and detail serve cached media through this site" do
    media = Nft::Media.new(@art)
    media.stub(:download, Rails.public_path.join("icon.png").binread) do
      media.preview
      media.original
    end
    get art_index_path, headers: @headers
    item = response.parsed_body.dig("props", "ownedArts").find { |row| row["id"] == @art.id }
    preview = item.fetch("thumbnailUrl")
    assert_includes preview, "/rails/active_storage/blobs/proxy/"
    get preview
    assert_response :success
    assert_equal "image/png", response.media_type

    get owned_art_path(@art), headers: @headers
    props = response.parsed_body.fetch("props")
    assert_equal preview, props.dig("ownedArt", "thumbnailUrl")
    original = props.dig("ownedArt", "imageUrl")
    assert_includes original, "/rails/active_storage/blobs/proxy/"
    assert_equal item["imageUrl"], original
    refute_equal preview, original
    assert_equal original, props.dig("meta", "og:image")

    @art.update!(image_url: "ipfs://changed")
    get owned_art_path(@art), headers: @headers
    assert_nil response.parsed_body.dig("props", "ownedArt", "thumbnailUrl")
    assert_equal "https://gateway.pinata.cloud/ipfs/changed", response.parsed_body.dig("props", "ownedArt", "imageUrl")
  end

  test "video playback redirects to storage for byte range requests" do
    @art.update!(animation_url: "https://nft-cdn.alchemy.com/movie.mp4")
    @art.video.attach(io: StringIO.new("movie"), filename: "movie.mp4", content_type: "video/mp4",
                      identify: false, metadata: { source: @art.animation_url, analyzed: true })

    get owned_art_path(@art), headers: @headers
    video = response.parsed_body.dig("props", "ownedArt", "animationUrl")
    assert_includes video, "/rails/active_storage/blobs/redirect/"
    get video
    assert_response :redirect
    follow_redirect!(headers: { "Range" => "bytes=1-3" })
    assert_response :partial_content
    assert_equal "ovi", response.body
  end

  test "hidden, sold and spam tokens leave all public routes" do
    [{visible: false}, {held: false}, {spam: true}].each do |flags|
      @art.update!({visible: true, held: true, spam: false}.merge(flags))
      get owned_art_path(@art)
      assert_response :not_found
      get art_index_path, headers: @headers
      assert_empty response.parsed_body.dig("props", "ownedArts")
      get sitemap_path
      refute_includes response.body, owned_art_path(@art)
    end
  end

  test "native and legacy IPFS paths work before the cache is populated" do
    %w[ipfs:// https://cloudflare-ipfs.com/ipfs/ https://ipfs.io/ipfs/].each do |prefix|
      @art.image_url = "#{prefix}cid/image.png"
      assert_equal "https://gateway.pinata.cloud/ipfs/cid/image.png", @art.display_image_url
    end
    @art.image_url = "https://example.org/image.png"
    assert_equal @art.image_url, @art.display_image_url
  end
end
