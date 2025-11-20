Rails.application.routes.draw do
  # Health check endpoint (direct access for ALB)
  get '/up', to: 'health#up'
  
  # API routes under /api namespace
  namespace :api do
    post '/signup', to: 'users#create'
    post '/login', to: 'auth#login'
    get '/profile', to: 'users#profile'
    # Health check also available under API
    get '/up', to: 'health#up'
  end
  
  # Direct routes for backward compatibility with ALB
  post '/signup', to: 'users#create'
  post '/login', to: 'auth#login'
  get '/profile', to: 'users#profile'
end
