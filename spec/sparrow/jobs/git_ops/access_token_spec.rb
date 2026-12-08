# frozen_string_literal: true

RSpec.describe Sparrow::Jobs::GitOps::AccessToken do
  let(:repos) { %w[anipos/config anipos/sparrow] }

  def stub_env(env)
    allow(ENV).to receive(:fetch).and_call_original
    %w[GITHUB_TOKEN GITHUB_APP_ID GITHUB_APP_PRIVATE_KEY].each do |name|
      allow(ENV).to receive(:fetch).with(name, nil).and_return(env[name])
    end
  end

  context "without GitHub App credentials" do
    it "returns GITHUB_TOKEN" do
      stub_env("GITHUB_TOKEN" => "pat")
      access_token = described_class.new(repos:)

      expect(access_token.token).to eq("pat")
    end

    it "returns GITHUB_TOKEN when only the app id is set" do
      stub_env("GITHUB_TOKEN" => "pat", "GITHUB_APP_ID" => "1")
      access_token = described_class.new(repos:)

      expect(access_token.token).to eq("pat")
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
      stub_env(env)
      stub_request(:get, "https://api.github.com/repos/anipos/config/installation")
        .with { |request| signed_by_app?(request) }
        .to_return(status: 200, headers: json, body: { id: 42 }.to_json)
      stub_request(:post, "https://api.github.com/app/installations/42/access_tokens")
        .with(body: { repositories: %w[config sparrow] }) { |request| signed_by_app?(request) }
        .to_return(status: 201, headers: json, body: { token: "installation-token" }.to_json)
    end

    it "returns an installation access token scoped to the repositories" do
      access_token = described_class.new(repos:)

      expect(access_token.token).to eq("installation-token")
    end
  end
end
