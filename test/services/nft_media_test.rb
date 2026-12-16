require "test_helper"
require "minitest/mock"

class NftMediaTest < ActiveSupport::TestCase
  setup do
    @art = OwnedArt.create!(name: "Art", token_id: "1", contract_address: "KT1abc",
                            blockchain: "tezos", image_url: "ipfs://cid")
    @media = Nft::Media.new(@art)
  end

  test "only a complete production configuration opts into R2" do
    env = %w[CLOUDFLARE_ACCOUNT_ID CLOUDFLARE_ACCESS_KEY_ID CLOUDFLARE_SECRET_ACCESS_KEY CLOUDFLARE_BUCKET].index_with("set")
    assert_equal "cloudflare", Nft::Media.storage_service(env: env, production: true)
    assert_equal "test", Nft::Media.storage_service(env: env, production: false)
    assert_equal "test", Nft::Media.storage_service(env: {}, production: true)
    env.each_key do |key|
      assert_equal "test", Nft::Media.storage_service(env: env.merge(key => " "), production: true)
    end
  end

  test "preview is reused across gateway changes and retried after a bad response" do
    image = Rails.public_path.join("icon.png").binread
    @media.stub(:download, image) { @media.preview }
    blob = @art.preview.blob
    @art.update!(image_url: "https://ipfs.io/ipfs/cid")
    @media.stub(:download, ->(*) { flunk "Unexpected download" }) { @media.preview }
    @art.update!(image_url: "ipfs://new")
    @media.stub(:download, "<html>error</html>") { assert_raises(RuntimeError) { @media.preview } }
    assert_equal blob, @art.preview.blob
    @media.stub(:download, image) { @media.preview }
    refute_equal blob, @art.preview.blob
  end

  test "does not download arbitrary token URLs or non-media content" do
    @art.image_url = "https://gateway.pinata.cloud.example.org/ipfs/file"
    @media.stub(:download, ->(*) { flunk "Unexpected download" }) { @media.original }
    @art.image_url = "ipfs://cid"
    @media.stub(:download, "<svg></svg>") { assert_raises(RuntimeError) { @media.original } }
    refute @art.original.attached?
  end
end
