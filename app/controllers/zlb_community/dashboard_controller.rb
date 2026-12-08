# frozen_string_literal: true

module ::ZlbCommunity
  class DashboardController < ZlbCommunity::BaseController
    before_action :fetch_category_definition_topic_list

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

    def serialize_subcategories
      subcategories =
        Category
          .secured(guardian)
          .where(parent_category: @category)
          .order(post_count: :desc, id: :asc)
          .limit(9)
      serialize_data(subcategories, CategorySerializer)
    end

    def index_data
      {
        community: {
          name: @group.name_full_preferred,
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
          background_image_url: @category.uploaded_background&.url,
          background_image_dark_url: @category.uploaded_background_dark&.url,
        },
        subcategories: serialize_subcategories(),
        pinned_topic_list: serialize_category_definition_topic_list(),
      }
    end
  end
end
