module Api
  module V1
    class SessionsController < ApplicationController
      skip_before_action :authenticate!, only: :create
      rate_limit to: 10, within: 3.minutes, only: :create,
        with: -> { render_error :too_many_requests, "rate_limited", "Too many login attempts" }

      def create
        user = User.sign_in(email: params.require(:email), password: params.require(:password))
        return render_error(:unauthorized, "invalid_credentials", "Invalid email or password") unless user

        session, token = Session.start!(user)
        render json: {
          token: token,
          expires_at: session.expires_at.iso8601,
          user: { id: user.id, name: user.name, email: user.email }
        }, status: :created
      end

      def destroy
        current_session.destroy!
        head :no_content
      end
    end
  end
end
