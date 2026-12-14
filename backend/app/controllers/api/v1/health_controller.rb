# frozen_string_literal: true

module Api
  module V1
    # Health check endpoint for monitoring
    class HealthController < BaseController
      skip_before_action :authenticate_user!, only: [:show]
      skip_before_action :ensure_json_request, only: [:show]

      # GET /api/v1/health
      def show
        services = check_services
        healthy = healthy_services?(services)

        render json: health_payload(services, healthy),
               status: healthy ? :ok : :service_unavailable
      rescue StandardError => e
        Rails.logger.error("Health check failed: #{e.class}: #{e.message}")
        render json: health_payload({}, false, error: 'Health check failed'),
               status: :service_unavailable
      end

      private

      def health_payload(services, healthy, error: nil)
        payload = {
          status: healthy ? 'healthy' : 'unhealthy',
          timestamp: Time.current.iso8601,
          version: Rails.application.config.version || '1.0.0',
          environment: Rails.env,
          services: services,
        }
        payload[:error] = error if error
        payload
      end

      def healthy_services?(services)
        services[:database][:status] == 'up' &&
          services[:cache][:status] == 'up' &&
          services[:external_api][:status] == 'configured'
      end

      def check_services
        {
          database: check_database,
          cache: check_cache,
          external_api: check_external_api,
        }
      end

      def check_database
        ActiveRecord::Base.connection.execute('SELECT 1')
        { status: 'up', message: 'Database is accessible' }
      rescue StandardError => e
        Rails.logger.error("Health check database error: #{e.class}: #{e.message}")
        { status: 'down', message: 'Database is not accessible' }
      end

      def check_cache
        Rails.cache.write('health_check', Time.current.to_i)
        Rails.cache.read('health_check')
        Rails.cache.delete('health_check')

        { status: 'up', message: 'Cache is accessible' }
      rescue StandardError => e
        Rails.logger.error("Health check cache error: #{e.class}: #{e.message}")
        { status: 'down', message: 'Cache is not accessible' }
      end

      def check_external_api
        # Don't make actual API calls in health check to avoid rate limits
        # Just verify configuration is present
        if ENV['CURRENCY_API_KEY'].present?
          { status: 'configured', message: 'API key is configured' }
        else
          { status: 'not_configured', message: 'API key is missing' }
        end
      end
    end
  end
end
