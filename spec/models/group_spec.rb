# frozen_string_literal: true
require "rails_helper"

RSpec.describe Group do
  it { is_expected.to have_one(:category_community_group).dependent(:destroy) }
  it { is_expected.to have_one(:community_category).through(:category_community_group) }
end
