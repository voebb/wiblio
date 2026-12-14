# frozen_string_literal: true

module ::ZlbCommunity
  class CategoryPostCountsController < BaseController
    def index
      render json: { counts: CategoryPostCounts.for(category: @category, guardian:) }
    end
  end
end
