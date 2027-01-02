require "test_helper"
require "minitest/mock"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  test "sign-in attempts are limited" do
    # The test cache stores nothing, so count in memory here.
    memory = ActiveSupport::Cache::MemoryStore.new
    SessionsController.cache_store.stub(:increment, ->(*args, **options) { memory.increment(*args, **options) }) do
      10.times do
        post session_path, params: { email: users(:one).email, password: "wrong" }
        assert_redirected_to new_session_path
      end

      sign_in_as users(:one)
      assert_response :too_many_requests
      get new_toy_path
      assert_redirected_to root_path

      travel 4.minutes do
        sign_in_as users(:one)
        get new_toy_path
        assert_response :success
      end
    end
  end
end
