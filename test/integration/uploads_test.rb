require "test_helper"

class UploadsTest < ActionDispatch::IntegrationTest
  test "direct uploads are off" do
    blob = { filename: "a.png", byte_size: 1, checksum: "AAAAAAAAAAAAAAAAAAAAAA==", content_type: "image/png" }
    assert_no_difference "ActiveStorage::Blob.count" do
      post rails_direct_uploads_path, params: { blob: blob }, as: :json
      assert_response :not_found

      sign_in_as users(:one)
      post rails_direct_uploads_path, params: { blob: blob }, as: :json
      assert_response :not_found
    end
  end

  test "only the owner can add pictures, and every picture type is resized" do
    params = -> { { toy: { name: "Robot", release_date: "2020-01-01", images: pictures } } }
    assert_no_difference "ActiveStorage::Blob.count" do
      post toys_path, params: params.call
      assert_redirected_to root_path
    end

    sign_in_as users(:one)
    post toys_path, params: params.call
    toy = Toy.find_by!(name: "Robot")
    assert_redirected_to toy_path(toy)

    get toy_path(toy), headers: { "X-Inertia" => "true", "X-Inertia-Version" => InertiaRails.configuration.version }
    urls = response.parsed_body.dig("props", "toy", "images")
    assert_equal 5, urls.size
    urls.each do |url|
      get url
      follow_redirect!
      assert_response :success
      assert_equal [800, 800], Vips::Image.new_from_buffer(response.body, "").size, url
    end
  end

  test "unsupported picture formats are refused" do
    blob = ActiveStorage::Blob.create_and_upload!(io: StringIO.new("P6 1 1 255\n\xFF\x00\x00".b), filename: "a.png",
                                                  content_type: "image/png", identify: false)
    assert_raises(Vips::Error) { blob.variant(resize_to_fill: [800, 800]).processed }
  end

  private

  def pictures
    source = Vips::Image.new_from_file(Rails.public_path.join("icon.png").to_s)
    %w[png jpg gif webp avif].map do |type|
      file = Tempfile.new(["picture", ".#{type}"], binmode: true)
      file.write(source.write_to_buffer(".#{type}"))
      file.rewind
      Rack::Test::UploadedFile.new(file, Marcel::MimeType.for(name: file.path))
    end
  end
end
