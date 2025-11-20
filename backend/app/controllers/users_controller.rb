class UsersController < ApplicationController
  skip_before_action :authorize_request, only: :create

  def create
    user = User.new(user_params)
    if user.save
      render json: { message: 'User created successfully' }
    else
      render json: user.errors, status: :unprocessable_entity
    end
  end

  # Add this profile action!
  def profile
    render json: { email: @current_user.email }
  end

private
  def user_params
    params.permit(:email, :password, :password_confirmation)
  end
end
