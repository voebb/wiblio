# frozen_string_literal: true

module ::ZlbCommunity
  class PermissionsController < ::Admin::AdminController
    requires_plugin PLUGIN_NAME
    before_action :prevent_storage

    def show
      respond_to do |format|
        format.html { render body: nil }
        format.json { render json: PermissionInspection.new(guardian).options }
      end
    end

    # POST keeps the account and object identifiers out of browser history.
    def check
      render json:
               PermissionInspection.new(guardian).check(
                 permission: params[:permission],
                 username: params[:username],
                 category_id: params[:category_id],
                 child_id: params[:child_id],
                 target_id: params[:target_id],
               )
    end

    private

    def prevent_storage
      response.headers["Cache-Control"] = "private, no-store"
    end
  end
end
