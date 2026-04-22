# frozen_string_literal: true

module PageObjects
  module Pages
    class ZlbCommunityInviteForm < InviteForm
      def fill_email(email)
        find("#new-account-email").fill_in(with: email)
      end

      def check_age_confirmation
        find("[name='age_confirmation']").check
      end
    end
  end
end
