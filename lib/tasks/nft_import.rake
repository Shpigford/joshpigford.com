namespace :nft do
  desc "Refresh both wallets, then cache previews before downloading full artwork"
  task sync_all: :environment do
    failed = []
    %w[ethereum tezos].each do |chain|
      puts "#{chain}: #{Nft::Sync.new(chain).call} tokens"
    rescue StandardError => error
      # Keep the other chain and the last complete inventory usable.
      warn "#{chain} sync failed (#{error.class})"
      failed << chain
    end
    Rake::Task["nft:media"].invoke
    abort "Failed to sync #{failed.join(', ')}" if failed.any?
  end

  desc "Sync Ethereum holdings from Alchemy"
  task sync: :environment do
    Nft::Sync.new("ethereum").call
  end

  desc "Sync Tezos holdings from TzKT"
  task sync_tezos: :environment do
    Nft::Sync.new("tezos").call
  end

  desc "Cache missing NFT media and retry failed downloads"
  task media: :environment do
    service = Nft::Media.storage_service
    failures = 0
    %i[preview video original].each do |kind|
      scope = OwnedArt.visible.where.not(last_synced_at: nil).includes("#{kind}_attachment" => :blob)
      scope.find_each do |art|
        Nft::Media.new(art, service: service).public_send(kind)
      rescue StandardError => error
        failures += 1
        warn "Art #{art.id} #{kind} failed (#{error.class})"
      end
    end
    warn "#{failures} media downloads will retry next sync" if failures.positive?
  end

  desc "Restore IPFS URIs from legacy gateways"
  task fix_ipfs_urls: :environment do
    puts "Fixing IPFS URLs..."
    
    fixed_count = 0
    
    OwnedArt.where.not(image_url: nil).find_each do |art|
      new_url = art.image_url.sub(OwnedArt::IPFS_PREFIX, 'ipfs://')
      next if new_url == art.image_url

      if art.update(image_url: new_url)
        fixed_count += 1
        puts "  ✓ Fixed: #{art.name}"
      else
        puts "  ✗ Failed to fix: #{art.name}"
      end
    end
    
    puts "\nFixed #{fixed_count} NFT image URLs"
  end
  
  desc "Show stats about owned NFTs"
  task stats: :environment do
    total = OwnedArt.count
    visible = OwnedArt.visible.count
    hidden = total - visible

    puts "NFT Statistics:"
    puts "Total NFTs: #{total}"
    puts "Visible: #{visible}"
    puts "Hidden: #{hidden}"

    # Blockchain breakdown
    puts "\nBy Blockchain:"
    OwnedArt.group(:blockchain).count.each do |blockchain, count|
      puts "  #{blockchain.capitalize}: #{count} NFTs"
    end

    if total > 0
      puts "\nTop Collections:"
      OwnedArt.group(:collection_name)
              .where.not(collection_name: nil)
              .order('count_all DESC')
              .limit(10)
              .count
              .each do |collection, count|
        puts "  #{collection}: #{count} NFTs"
      end
    end
  end
end
