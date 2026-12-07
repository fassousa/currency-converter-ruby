# frozen_string_literal: true

module Api
  module V1
    class BaseController < ActionController::API
      include ErrorResponses

      before_action :authenticate_user!
      before_action :ensure_json_request
      around_action :with_event_context

      private

      def with_event_context
        Rails.event.set_context(request_id: request.request_id, user_id: current_user&.id)
        yield
      ensure
        Rails.event.clear_context
      end

      def ensure_json_request
        return if request.format.json? || request.format.html?

        render json: { error: 'Unsupported Media Type' }, status: :unsupported_media_type
      end
    end
  end
end
