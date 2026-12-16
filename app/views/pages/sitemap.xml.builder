xml.instruct!
xml.urlset(xmlns: "http://www.sitemaps.org/schemas/sitemap/0.9") do
  @paths.uniq.each do |path|
    xml.url { xml.loc "https://joshpigford.com#{path}" }
  end
end
