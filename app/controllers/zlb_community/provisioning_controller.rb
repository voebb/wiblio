# frozen_string_literal: true

module ::ZlbCommunity
  class ProvisioningController < ::ApplicationController
    requires_plugin PLUGIN_NAME

    skip_before_action :check_xhr, only: :new
    before_action :ensure_logged_in

    def new
      ProvisionCommunity.ensure_authorized!(current_user)
      render "default/empty"
    end

    def create
      category = ProvisionCommunity.call(name: params[:name], user: current_user)
      render json: { category_id: category.id }, status: :created
    rescue ProvisionCommunity::ModerationDisabled
      render_json_error(I18n.t("zlb_community.provisioning.moderation_disabled"))
    rescue ProvisionCommunity::InvalidName
      render_json_error(I18n.t("zlb_community.provisioning.invalid_name"))
    rescue ProvisionCommunity::NameTaken
      render_json_error(I18n.t("zlb_community.provisioning.name_taken"), status: :conflict)
    rescue ActiveRecord::RecordInvalid
      render_json_error(I18n.t("zlb_community.provisioning.creation_failed"))
    end
  end
end
