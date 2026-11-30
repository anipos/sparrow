# frozen_string_literal: true

RSpec.describe Sparrow::Jobs::GitOps::AccessToken do
  let(:repo) { "anipos/sparrow" }

  context "without GitHub App credentials" do
    it "returns GITHUB_TOKEN" do
      token = described_class.new(repo:, env: { "GITHUB_TOKEN" => "pat" })

      expect(token.to_s).to eq("pat")
    end

    it "returns GITHUB_TOKEN when only the app id is set" do
      env = { "GITHUB_TOKEN" => "pat", "GITHUB_APP_ID" => "1" }
      token = described_class.new(repo:, env:)

      expect(token.to_s).to eq("pat")
    end
  end

  context "with GitHub App credentials" do
    let(:key) { OpenSSL::PKey::RSA.new(2048) }
    let(:env) do
      {
        "GITHUB_TOKEN" => "pat",
        "GITHUB_APP_ID" => "123",
        "GITHUB_APP_PRIVATE_KEY" => key.to_pem
      }
    end
    let(:json) { { "Content-Type" => "application/json" } }

    def signed_by_app?(request)
      jwt = request.headers["Authorization"].delete_prefix("Bearer ")
      payload, = JWT.decode(jwt, key.public_key, true, algorithm: "RS256")
      payload["iss"] == "123" && payload["exp"] - payload["iat"] <= 600
    end

    before do
      stub_request(:get, "https://api.github.com/repos/anipos/sparrow/installation")
        .with { |request| signed_by_app?(request) }
        .to_return(status: 200, headers: json, body: { id: 42 }.to_json)
      stub_request(:post, "https://api.github.com/app/installations/42/access_tokens")
        .with { |request| signed_by_app?(request) }
        .to_return(status: 201, headers: json, body: { token: "installation-token" }.to_json)
    end

    it "returns an installation access token of the repository" do
      token = described_class.new(repo:, env:)

      expect(token.to_s).to eq("installation-token")
    end
  end
end
