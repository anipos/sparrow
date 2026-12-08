# frozen_string_literal: true

require "jwt"
require "octokit"
require "openssl"

module Sparrow
  module Jobs
    class GitOps < Base
      # @private
      # Resolves the token to call the GitHub API with. Authenticates as a
      # GitHub App when GITHUB_APP_ID and GITHUB_APP_PRIVATE_KEY are set, and
      # falls back to GITHUB_TOKEN otherwise.
      class AccessToken
        # GitHub rejects a JWT that expires more than 10 minutes ahead.
        JWT_TTL = 540
        # GitHub rejects a JWT issued in the future, so allow for clock drift.
        JWT_BACKDATE = 60

        # @param repos [Array<String>] "owner/name" of the repositories the
        #   token is for. They must share one owner, on which the GitHub App
        #   is installed.
        def initialize(repos:)
          @repos = repos
        end

        def token
          github_app? ? installation_token : ENV.fetch("GITHUB_TOKEN", nil)
        end

        private

        def github_app?
          app_id && private_key
        end

        def app_id
          ENV.fetch("GITHUB_APP_ID", nil)
        end

        def private_key
          ENV.fetch("GITHUB_APP_PRIVATE_KEY", nil)
        end

        def installation_token
          installation = app_client.find_repository_installation(@repos.first)
          app_client.create_app_installation_access_token(
            installation.id,
            repositories: @repos.map { |repo| repo.split("/").last }.uniq
          ).token
        end

        def app_client
          @app_client ||= Octokit::Client.new(bearer_token: jwt)
        end

        def jwt
          now = Time.now.to_i
          JWT.encode(
            { iat: now - JWT_BACKDATE, exp: now + JWT_TTL, iss: app_id },
            OpenSSL::PKey::RSA.new(private_key),
            "RS256"
          )
        end
      end
    end
  end
end
