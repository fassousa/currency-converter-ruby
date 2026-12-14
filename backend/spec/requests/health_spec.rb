# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Health Check' do
  describe 'GET /api/v1/health' do
    let(:json) { response.parsed_body }

    before do
      allow(ActiveRecord::Base.connection).to receive(:execute).with('SELECT 1').and_return(nil)
      allow(Rails.cache).to receive_messages(write: true, read: 1, delete: true)
    end

    it 'returns 200 and healthy when database, cache and external API are OK' do
      get '/api/v1/health'
      expect(response).to have_http_status(:ok)
      expect(json).to include('status' => 'healthy', 'environment' => 'test')
      expect(json).to have_key('timestamp').and have_key('version')
      expect(json['services']).to include(
        'database' => include('status' => 'up'),
        'cache' => include('status' => 'up'),
        'external_api' => include('status' => 'configured'),
      )
    end

    it 'does not require an Accept header' do
      get '/api/v1/health', headers: { 'Accept' => '*/*' }
      expect(response).to have_http_status(:ok)
      expect(response.parsed_body['status']).to eq('healthy')
    end

    it 'returns 503 and unhealthy when database is down without leaking raw errors' do
      allow(ActiveRecord::Base.connection).to receive(:execute)
        .with('SELECT 1').and_raise(StandardError, 'password=supersecret tenant not found')
      get '/api/v1/health'
      expect(response).to have_http_status(:service_unavailable)
      expect(json['status']).to eq('unhealthy')
      expect(json.dig('services', 'database')).to include(
        'status' => 'down', 'message' => 'Database is not accessible',
      )
      expect(response.body).not_to include('supersecret')
    end

    it 'returns 503 and unhealthy when cache is down' do
      allow(Rails.cache).to receive(:write).and_raise(StandardError, 'Cache error')
      get '/api/v1/health'
      expect(response).to have_http_status(:service_unavailable)
      expect(json['status']).to eq('unhealthy')
      expect(json.dig('services', 'cache')).to include(
        'status' => 'down', 'message' => 'Cache is not accessible',
      )
    end

    it 'returns 503 and unhealthy when the external API key is missing' do
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with('CURRENCY_API_KEY').and_return(nil)
      get '/api/v1/health'
      expect(response).to have_http_status(:service_unavailable)
      expect(json['status']).to eq('unhealthy')
      expect(json.dig('services', 'external_api')).to include(
        'status' => 'not_configured', 'message' => 'API key is missing',
      )
    end
  end
end
