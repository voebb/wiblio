# frozen_string_literal: true

::ZlbCommunity::Engine.routes.draw do
  get "/c/:category_id/dashboard" => "dashboard#index"
  get "/c/:category_id/welcome" => "welcome#show"
end

Discourse::Application.routes.draw { mount ZlbCommunity::Engine, at: "zlb-community" }
