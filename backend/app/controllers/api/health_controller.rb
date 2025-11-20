class Api::HealthController < ApplicationController
  skip_before_action :authorize_request, only: :up

  def up
    render json: { status: 'ok', timestamp: Time.current }
  end
end