# frozen_string_literal: true

# Service for logging external API calls
class ApiCallLogger
  class << self
    def log_request(service:, endpoint:, params: {}, _headers: {})
      Rails.event.notify(
        'external_api_request',
        service: service,
        endpoint: endpoint,
        params: sanitize_params(params),
      )
    end

    def log_response(service:, endpoint:, status:, duration_ms:, success:, error: nil) # rubocop:disable Metrics/ParameterLists
      Rails.event.notify(
        'external_api_response',
        service: service,
        endpoint: endpoint,
        status: status,
        duration_ms: duration_ms.round(2),
        success: success,
        error: error&.message,
      )
    end

    def log_cache_hit(service:, cache_key:)
      Rails.event.notify('cache_hit', service: service, cache_key: cache_key)
    end

    def log_cache_miss(service:, cache_key:)
      Rails.event.notify('cache_miss', service: service, cache_key: cache_key)
    end

    private

    def sanitize_params(params)
      # Remove sensitive data like API keys
      params.except(:apikey, :api_key, :secret, :token, :password)
    end
  end
end
