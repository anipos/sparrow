# frozen_string_literal: true

lib = File.expand_path("lib", __dir__)
$LOAD_PATH.unshift(lib) unless $LOAD_PATH.include?(lib)
require "sparrow/version"

Gem::Specification.new do |spec|
  spec.name          = "sparrow"
  spec.version       = Sparrow::VERSION
  spec.authors       = ["Shouichi Kamiya"]
  spec.email         = ["shouichi.kamiya@gmail.com"]

  spec.summary       = "Cloud Build events consumer."
  spec.description   = <<~DESC
    Reacts to cloud build events and does the work such as sending slack
    notifications and rewriting kubernetes manifests.
  DESC
  spec.homepage = "https://github.com/anipos/sparrow"

  # Prevent pushing this gem to RubyGems.org. To allow pushes either set the
  # 'allowed_push_host' to allow pushing to a single host or delete this
  # section to allow pushing to any host.
  if spec.respond_to?(:metadata)
    spec.metadata["allowed_push_host"] = "TODO: Set to 'http://mygemserver.com'"

    spec.metadata["homepage_uri"] = spec.homepage
    spec.metadata["source_code_uri"] = spec.homepage
    spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/master/CHANGELOG.md"
  else
    raise "RubyGems 2.0 or newer is required to protect against " \
          "public gem pushes."
  end

  spec.required_ruby_version = ">= 3.2.0"

  # Globbing instead of `git ls-files` lets the docker build run without .git.
  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir.glob("{exe,lib}/**/*").select { File.file?(_1) } + %w[LICENSE README.md]
  end
  spec.bindir        = "exe"
  spec.executables   = spec.files.grep(%r{^exe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  spec.add_dependency "google-cloud-pubsub", ">= 3.0", "< 4.0"
  # Until oj 3.17.7 ships. https://github.com/ohler55/oj/issues/1104
  spec.add_dependency "json", "< 4"
  spec.add_dependency "jwt", ">= 2.0", "< 4.0"
  spec.add_dependency "octokit", ">= 4.15", "< 11.0"
  spec.add_dependency "ougai", ">= 1.8", "< 3.0"
  spec.add_dependency "sentry-ruby", ">= 4", "< 8"

  spec.metadata["rubygems_mfa_required"] = "true"
end
