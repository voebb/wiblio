# frozen_string_literal: true

module ::ZlbCommunity
  class DashboardController < ZlbCommunity::BaseController
    before_action :fetch_category_definition_topic_list, only: :index

    def review_status
      review = CommunityReviewQueue.sidebar(guardian, @category.id)
      respond_to do |format|
        format.html do
          raise Discourse::InvalidAccess unless review
          store_preloaded("wiblio:moderation", MultiJson.dump(review))
          render "default/empty"
        end
        format.json { render json: { review: } }
      end
    end

    def index
      # As this will be used as the main landing page for users, where users might
      # often get to with a full HTML request (not a client side naviation = json request),
      # we use `store_preloaded` here and `PreloadStore` on the ember side.
      # This prevents us from doing 2 requests to render the page and will speed things up.
      # This is also how Discourse core does it for the categories index.
      data = index_data
      respond_to do |format|
        format.html do
          store_preloaded("zlb-community-dashboard", MultiJson.dump(data))
          render "default/empty"
        end

        format.json { render json: data }
      end
    end

    private

    def fetch_category_definition_topic_list
      return if @category&.topic_id.blank?

      @category_definition_topic_list =
        TopicQuery.new(current_user, guardian: guardian).create_list(
          :latest,
          { preload_posters: true, unordered: true },
          Topic.where(id: @category.topic_id),
        )
    end

    def serialize_category_definition_topic_list
      return if @category_definition_topic_list.blank?

      serialize_data(@category_definition_topic_list, TopicListSerializer, root: "topic_list")
    end

    def serialize_subcategories(counts)
      children = Category.secured(guardian).where(parent_category: @category)
      ids =
        children
          .pluck(:id)
          .sort_by { |id| [-counts.fetch(id, 0), id] }
          .first(CategoryExtension::SUBCATEGORY_LIMIT)
      serialize_data(children.in_order_of(:id, ids), CategorySerializer)
    end

    def index_data
      cover = "/zlb-community/c/#{@category.id}/cover.jpg" if CommunityCover.exists?(@category)
      counts = CategoryPostCounts.for(category: @category, guardian:)
      permanent_id = community_permissions.lobby_event_id(@category)
      {
        community: {
          lobby_event_id: permanent_id,
          event_lobbies: CurrentCommunityEvents.lobbies(@category, guardian:, permanent_id:),
          review: CommunityReviewQueue.sidebar(guardian, @category.id),
          can_manage: community_permissions.allowed?("community.manage", target: @category),
          name: @group.name_full_preferred,
          group_name: @group.name,
          description:
            PrettyText.excerpt(
              @group.bio_cooked,
              200,
              strip_links: true,
              strip_images: true,
              keep_emoji_images: true,
              text_entities: true,
            ),
          category: {
            id: @category.id,
            slug: @category.slug,
          },
          background_image_url: cover || @category.uploaded_background&.url,
          background_image_dark_url: cover || @category.uploaded_background_dark&.url,
        },
        subcategories: serialize_subcategories(counts),
        post_counts: counts,
        pinned_topic_list: serialize_category_definition_topic_list(),
      }
    end
  end
end
