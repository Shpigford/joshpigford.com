# Hatchbox shares tmp/cache across releases, but each release has a fresh public/.
# Vite Ruby can skip SSR based on the previous release's digest and the new
# client manifest. Puma silently skips the worker if the bundle is absent.
Rake::Task["vite:build_all"].enhance do
  next unless ViteRuby.config.ssr_build_enabled

  bundle = ViteRuby.config.ssr_output_dir.join("ssr.js")
  ViteRuby.commands.build_from_task("--ssr", "--force") unless bundle.size?
  abort "Missing Inertia SSR bundle: #{bundle}" unless bundle.size?
end
