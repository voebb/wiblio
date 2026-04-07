# frozen_string_literal: true

ZlbCommunity::Engine.routes.draw do
  get "/examples" => "examples#index"
  # define routes here
end

Discourse::Application.routes.draw { mount ::ZlbCommunity::Engine, at: "zlb-community" }
