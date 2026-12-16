class PagesController < ApplicationController
  def home
    set_meta(description: "Josh Pigford, founder of FirstIndex and Knockoff. Explore what I’m building, browse past projects, and read my writing.")
    render inertia: "Home"
  end

  def sitemap
    @paths = [root_path, articles_path, projects_path, investments_path, podcasts_path,
              books_path, art_index_path, guestbook_entries_path, toys_path]
    @paths.concat Article.where(publish_at: ..Time.current).pluck(:slug).map { |slug| article_path(slug) }
    @paths.concat Project.pluck(:slug).map { |slug| project_path(slug) }
    @paths.concat OwnedArt.visible.select(:id, :name).map { |art| owned_art_path(art) }
    @paths.concat MadeArt.pluck(:slug).map { |slug| made_art_path(slug) }
    @paths.concat Toy.where.not(release_date: nil).select(:id, :name).map { |toy| toy_path(toy) }
  end
end
