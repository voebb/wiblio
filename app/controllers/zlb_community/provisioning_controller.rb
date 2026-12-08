# frozen_string_literal: true

module ::ZlbCommunity
  class ProvisioningController < ::ApplicationController
    requires_plugin PLUGIN_NAME

    skip_before_action :check_xhr, only: :new
    before_action :ensure_logged_in
    before_action :ensure_can_provision

    def new
      render "default/empty"
    end

    def create
      if !SiteSetting.enable_category_group_moderation?
        return render_json_error(I18n.t("zlb_community.provisioning.moderation_disabled"))
      end

      category = ProvisionCommunity.call(name: params[:name], user: current_user)
      render json: { category_id: category.id }, status: :created
    rescue ProvisionCommunity::InvalidName
      render_json_error(I18n.t("zlb_community.provisioning.invalid_name"))
    rescue ProvisionCommunity::NameTaken
      render_json_error(I18n.t("zlb_community.provisioning.name_taken"), status: :conflict)
    rescue ActiveRecord::RecordInvalid
      render_json_error(I18n.t("zlb_community.provisioning.creation_failed"))
    end

    private

    def ensure_can_provision
      raise Discourse::InvalidAccess unless current_user.can_create_zlb_community?
    end
  end
end
