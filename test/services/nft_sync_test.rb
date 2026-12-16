require "test_helper"
require "minitest/mock"

class NftSyncTest < ActiveSupport::TestCase
  setup do
    @sync = Nft::Sync.new("ethereum", env: { "ALCHEMY_API_KEY" => "key", "NFT_CONTRACT_ADDRESS" => "wallet" })
    @art = OwnedArt.create!(name: "Example", token_id: "1", contract_address: "0xABC",
                            visible: false, last_synced_at: 2.days.ago)
  end

  def token(id, spam: false)
    { "contract" => { "address" => "0xabc", "isSpam" => spam }, "name" => "Example", "tokenId" => id }
  end

  def run_pages(*pages)
    @sync.stub(:fetch, ->(*) { pages.shift }) { @sync.call }
  end

  test "all pages reconcile sales and returns without changing manual visibility or entries" do
    manual = OwnedArt.create!(name: "Manual", contract_address: "manual", token_id: "3")
    run_pages({ "ownedNfts" => [token("2")], "totalCount" => 2, "pageKey" => "next" },
              { "ownedNfts" => [token("4", spam: true)], "totalCount" => 2 })
    refute @art.reload.held?
    assert manual.reload.held?
    assert_equal %w[2 3], OwnedArt.visible.order(:token_id).pluck(:token_id)
    run_pages("ownedNfts" => [token("1")], "totalCount" => 1)
    assert @art.reload.held?
    refute @art.visible?
    assert_equal [manual], OwnedArt.visible.to_a
  end

  test "missing, incomplete, duplicate and malformed pages leave inventory intact" do
    assert_raises(KeyError) { run_pages({ "ownedNfts" => [token("2")], "totalCount" => 2, "pageKey" => "cursor" }, {}) }
    assert_raises(RuntimeError) { run_pages("ownedNfts" => [], "totalCount" => 1) }
    assert_raises(RuntimeError) { run_pages("ownedNfts" => [token("2"), token("2")], "totalCount" => 2) }
    assert_raises(KeyError) { run_pages("ownedNfts" => [token("2"), {}], "totalCount" => 2) }
    assert_equal [@art], OwnedArt.all.to_a
    assert @art.reload.held?
  end

  test "Tezos holdings are reconciled independently, excluding fungible balances" do
    @sync = Nft::Sync.new("tezos", env: { "TEZOS_CONTRACT_ADDRESS" => "wallet" })
    nft = { "token" => { "contract" => { "address" => "KT1abc" }, "tokenId" => "0",
                         "metadata" => { "name" => "Art", "displayUri" => "ipfs://cid" } } }
    currency = { "token" => { "metadata" => { "decimals" => "6" } } }
    run_pages(2, [nft, currency])
    assert_equal ["Art"], OwnedArt.visible.pluck(:name)
    assert_raises(RuntimeError) { run_pages(2, [nft]) }
    assert_equal ["Art"], OwnedArt.visible.pluck(:name)
    run_pages(0)
    assert_empty OwnedArt.visible
    assert @art.reload.held?
  end
end
