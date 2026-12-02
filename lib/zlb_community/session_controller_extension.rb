# frozen_string_literal: true

module ::ZlbCommunity
  module SessionControllerExtension
    private

    def invite_login_code_redirect(invite, user)
      welcome_path = InviteWelcome.path_for(invite)
      welcome_path ? path(welcome_path) : super
    end
  end
end
