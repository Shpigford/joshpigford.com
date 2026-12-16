require "test_helper"
require "open3"

class SsrBuildTest < ActiveSupport::TestCase
  test "an unchanged frontend still builds SSR in a new release" do
    Dir.mktmpdir("deploy-", Rails.root.join("tmp")) do |dir|
      2.times do |release|
        output = Pathname(dir).join(release.to_s)
        env = {
          "VITE_RUBY_BUILD_CACHE_DIR" => "#{dir}/cache",
          "VITE_RUBY_PUBLIC_OUTPUT_DIR" => output.relative_path_from(Rails.public_path).to_s,
          "VITE_RUBY_SSR_OUTPUT_DIR" => output.join("ssr").to_s
        }
        log, status = Open3.capture2e(env, "bin/rails", "vite:build_all")
        assert status.success?, log
        assert output.join("ssr/ssr.js").size?, log
      end
    end
  end
end
