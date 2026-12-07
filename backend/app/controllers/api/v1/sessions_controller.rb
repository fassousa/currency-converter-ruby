# frozen_string_literal: true

module Api
  module V1
    class SessionsController < Devise::SessionsController
      include RateLimitResponder

      respond_to :json

      rate_limit to: 10,
                 within: 1.minute,
                 by: -> { request.remote_ip },
                 store: Rails.cache,
                 only: :create,
                 with: -> { render_too_many_requests('Too many sign in attempts. Please try again later.') }

      private

      def respond_with(resource, _opts = {})
        render json: { message: 'Signed in successfully', user: { id: resource.id, email: resource.email } },
               status: :ok
      end

      def respond_to_on_destroy(**_opts)
        # `current_user` may be nil if the token is invalid/expired — Devise will handle that.
        if current_user
          sign_out(current_user)
          render json: { message: 'Signed out successfully' }, status: :ok
        else
          render json: { message: 'Signed out' }, status: :ok
        end
      end
    end
  end
end
