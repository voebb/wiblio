# frozen_string_literal: true

RSpec.describe UserOption do
  fab!(:user)
  fab!(:user_option) { user.user_option }

  describe "#homepage" do
    subject { user_option.homepage }

    it { is_expected.to be_nil }

    context "with an enabled plugin" do
      before { enable_current_plugin }

      it { is_expected.to eq "latest" }
    end
  end
end
