# frozen_string_literal: true

module ::ZlbCommunity
  class HandoutsController < BaseController
    def show
      post = Post.find_by(id: params[:post_id])
      filename, type, body = CommunityHandout.read(@category, post, guardian)
      response.headers["Cache-Control"] = "private, no-store"
      response.headers["X-Content-Type-Options"] = "nosniff"
      send_data body, type: type, filename: filename, disposition: "attachment"
    end
  end
end
