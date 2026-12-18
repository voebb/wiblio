# frozen_string_literal: true

::ZlbCommunity::Engine.routes.draw do
  get "/chat/:channel_id/emojis" => "chat_emojis#index", :constraints => { channel_id: /[0-9]+/ }
  get "/c/:category_id/management" => "management#show"
  post "/c/:category_id/management/category" => "management#category"
  post "/c/:category_id/management/cover" => "management#cover"
  post "/c/:category_id/management/membership" => "management#membership"
  scope "/c/:category_id", constraints: { category_id: /[0-9]+/ } do
    resources :emojis, only: %i[index show create destroy], constraints: { id: /[0-9]+/ }
  end
  get "/c/:category_id/cover" => "management#image"
  get "/c/:category_id/handouts/:post_id" => "handouts#show", :constraints => { post_id: /[0-9]+/ }
  post "/invitations/:category_id" => "community_invitations#respond"
  get "/posts/:post_id/moderation" => "community_posts#show"
  post "/posts/:post_id/moderation" => "community_posts#update"
  get "/new-community" => "provisioning#new"
  post "/new-community" => "provisioning#create", :defaults => { format: :json }
  get "/c/:category_id/review-status" => "dashboard#review_status", :defaults => { format: :json }
  get "/c/:category_id/moderation" => "dashboard#review_status"
  get "/c/:category_id/dashboard" => "dashboard#index"
  get "/c/:category_id/post-counts" => "category_post_counts#index", :defaults => { format: :json }
  get "/c/:category_id/welcome" => "welcome#show"
  get "/c/:category_id/calendar" => "calendar#index"
  get "/c/:category_id/event/:event_id/lobby" => "welcome#lobby"
end

Discourse::Application.routes.draw do
  mount ZlbCommunity::Engine, at: "zlb-community"
  scope "/admin/plugins/wiblio", constraints: AdminConstraint.new do
    get "/permissions" => "zlb_community/permissions#show"
    post "/permissions" => "zlb_community/permissions#check", :defaults => { format: :json }
  end
end
