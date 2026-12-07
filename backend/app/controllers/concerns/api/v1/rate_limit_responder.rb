# frozen_string_literal: true

module Api
  module V1
    module RateLimitResponder
      extend ActiveSupport::Concern

      private

      def render_too_many_requests(message = 'Rate limit exceeded. Please try again later.')
        render json: {
          error: {
            message: message,
            code: 'RATE_LIMIT_EXCEEDED',
            status: 429,
          },
        }, status: :too_many_requests
      end
    end
  end
end
