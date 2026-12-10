# frozen_string_literal: true

::ZlbCommunity::Engine.routes.draw do
  get "/new-community" => "provisioning#new"
  post "/new-community" => "provisioning#create", :defaults => { format: :json }
  get "/c/:category_id/dashboard" => "dashboard#index"
  get "/c/:category_id/welcome" => "welcome#show"
  get "/c/:category_id/calendar" => "calendar#index"
  get "/c/:category_id/event/:event_id/lobby" => "welcome#lobby"
end

Discourse::Application.routes.draw { mount ZlbCommunity::Engine, at: "zlb-community" }
