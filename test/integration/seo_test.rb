require "test_helper"

class SeoTest < ActionDispatch::IntegrationTest
  test "initial HTML and Inertia visits share the clean URL" do
    get art_index_path(sort: "name", utm_source: "test")
    assert_select 'link[rel="canonical"][href="https://joshpigford.com/art"]', count: 1
    assert_select 'meta[property="og:url"][content="https://joshpigford.com/art"]'
    assert_select 'meta[name="robots"]', count: 0

    get projects_path, headers: { "X-Inertia" => "true", "X-Inertia-Version" => InertiaRails.configuration.version }
    assert_equal "https://joshpigford.com/projects", response.parsed_body.dig("props", "meta", "og:url")
  end

  test "missing content returns a real 404" do
    get project_path("missing")
    assert_response :not_found
  end

  test "login is not indexed" do
    get new_session_path
    assert_select 'meta[name="robots"][content="noindex"]'
    assert_select 'link[rel="canonical"]', count: 0
  end

  test "sitemap lists public content only" do
    art = OwnedArt.create!(name: "Example", token_id: "123", contract_address: "abc", visible: true)
    hidden = OwnedArt.create!(name: "Hidden", token_id: "124", contract_address: "abc", visible: false)
    get sitemap_path
    assert_response :success
    urls = Nokogiri::XML(response.body, &:strict).remove_namespaces!.xpath("//loc").map(&:text)
    assert_includes urls, "https://joshpigford.com/"
    assert_empty urls.grep(%r{^https://joshpigford\.com/(articles|guestbook)(/|$)})
    assert_includes urls, "https://joshpigford.com#{project_path(projects(:one))}"
    assert_includes urls, "https://joshpigford.com#{owned_art_path(art)}"
    refute_includes urls, "https://joshpigford.com#{owned_art_path(hidden)}"
    refute_includes urls, "https://joshpigford.com#{new_session_path}"
  end
end
