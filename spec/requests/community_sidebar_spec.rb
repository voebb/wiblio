# frozen_string_literal: true

require_relative "../support/community_access_cases"

RSpec.describe "Community sidebar" do
  include_context "with separately moderated communities"

  it "only lists visible categories readable by the entire parent community" do
    mods.add(member)
    child.set_permissions(members.id => :readonly, mods.id => :full)
    child.save!
    Fabricate(:private_category, parent_category: root, group: mods)
    Fabricate(:private_category, parent_category: other, group: other_members)
    sign_in(member)

    get "/latest"

    expect(response.status).to eq(200)
    data = JSON.parse(Nokogiri.HTML5(response.body).at_css("script#data-preloaded").text)
    expect(JSON.parse(data.fetch("wiblio:community-wide-category-ids"))).to contain_exactly(
      child.id,
    )
  end
end
