class ArtController < ApplicationController
  def index
    @sort_by = params[:sort] || 'random'

    owned_arts = gallery

    owned_arts = case @sort_by
    when 'name'
      owned_arts.order(:name)
    when 'collection'
      owned_arts.order(:collection_name, :name)
    when 'blockchain'
      owned_arts.order(:blockchain, :name)
    else
      owned_arts.order(Arel.sql('RANDOM()'))
    end

    set_meta(title: "Art", description: "Browse the digital art and NFTs I’ve collected over the years, by name, collection, or blockchain.")
    render inertia: "Art/Index", props: {
      sortBy: @sort_by,
      ownedArts: owned_arts.with_attached_preview.with_attached_original.map do |art|
        source = art.display_image_url
        {
          id: art.id,
          param: art.to_param,
          name: art.name,
          imageUrl: cached_url(art.original, source) || source,
          thumbnailUrl: cached_url(art.preview, source),
          animationUrl: art.image_url.blank? ? art.animation_url : nil,
          collectionName: art.collection_name,
          visible: art.visible?
        }
      end
    }
  end

  def owned_show
    @owned_art = gallery.find(params[:id])
    source = @owned_art.display_image_url
    preview = cached_url(@owned_art.preview, source)
    original = cached_url(@owned_art.original, source)
    video = cached_url(@owned_art.video, @owned_art.animation_url)
    if @owned_art.visible?
      set_meta(title: @owned_art.name, image: original || preview || source, path: owned_art_path(@owned_art),
               description: @owned_art.description.presence || "#{@owned_art.name} from Josh Pigford’s art collection.")
    end
    render inertia: "Art/OwnedShow", props: {
      ownedArt: {
        param: @owned_art.to_param,
        name: @owned_art.name,
        description: @owned_art.description,
        collectionName: @owned_art.collection_name,
        blockchain: @owned_art.blockchain,
        contractSlug: @owned_art.contract_slug.presence || @owned_art.contract_address,
        contractAddress: @owned_art.contract_address,
        contractName: @owned_art.contract_name,
        tokenId: @owned_art.token_id,
        tokenType: @owned_art.token_type,
        externalUrl: @owned_art.external_url.to_s[%r{\Ahttps?://\S+\z}],
        imageUrl: original || source,
        thumbnailUrl: preview,
        animationUrl: video || @owned_art.animation_url,
        visible: @owned_art.visible?,
        attributesList: @owned_art.attributes_list
      }
    }
  end

  def made_show
    @made_art = MadeArt.find_by!(slug: params[:id])
    set_meta(title: @made_art.title, description: @made_art.description.presence || "#{@made_art.title} by Josh Pigford.")
    render inertia: "Art/MadeShow", props: {
      madeArt: {
        param: @made_art.to_param,
        title: @made_art.title,
        description: @made_art.description,
        seriesName: @made_art.series_name,
        year: @made_art.year,
        medium: @made_art.medium,
        dimensions: @made_art.dimensions,
        images: @made_art.images.map { |image| url_for(image.variant(resize_to_fill: [800, 800])) }
      }
    }
  end

  private

  def gallery
    user_signed_in? ? OwnedArt.current : OwnedArt.visible
  end

  def cached_url(attachment, source)
    return unless attachment.attached? && attachment.blob.metadata["source"] == source

    # Let storage handle byte ranges. The CDN can serve a full cached video on seek.
    return rails_storage_redirect_url(attachment) if attachment.blob.video?

    rails_storage_proxy_url(attachment)
  end
end
