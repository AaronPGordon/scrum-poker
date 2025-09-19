Rails.application.routes.draw do
  # Health check endpoint
  get '/healthcheck', to: 'health#show'
  # OAuth routes
  get '/auth/atlassian', to: 'oauth_callbacks#atlassian', as: :auth_atlassian
  get '/auth/atlassian/callback', to: 'oauth_callbacks#create'
  delete '/auth/disconnect', to: 'oauth_callbacks#destroy', as: :disconnect
  delete '/logout', to: 'sessions#destroy', as: :logout
  root 'welcome#index'
  
  resources :rooms do
    member do
      post 'close'
      post 'update_story_points'
    end
    collection do
      post 'join'
      get 'search_tickets'
    end
  end

  mount ActionCable.server => '/cable'
end