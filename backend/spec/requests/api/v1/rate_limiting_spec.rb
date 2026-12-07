# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::RateLimiting' do
  describe 'POST /api/v1/auth/sign_in' do
    let!(:user) { create(:user, email: 'ratelimit@example.com', password: 'password123') }
    let(:credentials) { { user: { email: user.email, password: 'password123' } } }

    it 'returns 429 after exceeding 10 requests per minute from the same IP' do
      10.times do
        post '/api/v1/auth/sign_in', params: credentials, as: :json
        expect(response).to have_http_status(:ok)
      end

      post '/api/v1/auth/sign_in', params: credentials, as: :json
      expect(response).to have_http_status(:too_many_requests)
      expect(response.parsed_body.dig('error', 'code')).to eq('RATE_LIMIT_EXCEEDED')
    end
  end

  describe 'POST /api/v1/transactions' do
    let(:user) { create(:user) }
    let(:auth_token) do
      post '/api/v1/auth/sign_in', params: { user: { email: user.email, password: user.password } }, as: :json
      response.headers['Authorization']
    end
    let(:auth_headers) { { 'Authorization' => auth_token } }

    before do
      Rails.cache.write("exchange_rate:USD:BRL:#{Date.current.strftime('%Y-%m-%d')}", '5.0')
    end

    it 'returns 429 after exceeding 60 requests per minute for the authenticated user' do
      payload = { from_currency: 'USD', to_currency: 'BRL', from_value: '10.00' }

      60.times do
        post '/api/v1/transactions', params: payload, headers: auth_headers, as: :json
        expect(response).to have_http_status(:created)
      end

      post '/api/v1/transactions', params: payload, headers: auth_headers, as: :json
      expect(response).to have_http_status(:too_many_requests)
      expect(response.parsed_body.dig('error', 'code')).to eq('RATE_LIMIT_EXCEEDED')
    end
  end
end
