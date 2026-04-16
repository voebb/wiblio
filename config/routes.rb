# frozen_string_literal: true

::ZlbCommunity::Engine.routes.draw { get "/c/:category_id/dashboard" => "dashboard#index" }

Discourse::Application.routes.draw { mount ZlbCommunity::Engine, at: "zlb-community" }
