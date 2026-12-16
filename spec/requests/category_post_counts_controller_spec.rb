# frozen_string_literal: true

RSpec.describe "Community category post counts" do
  fab!(:user)
  fab!(:group)
  fab!(:category, :category_with_definition)
  let(:path) { "/zlb-community/c/#{category.id}/post-counts.json" }

  before do
    SiteSetting.zlb_community_enabled = true
    ZlbCommunity::CategoryCommunityGroup.create!(category:, group:)
    sign_in(user)
  end

  it "requires community access" do
    get path
    expect(response.status).to eq(403)
  end

  it "counts published posts and replies per visible category without cached counters" do
    group.add(user)
    child = Fabricate(:category_with_definition, parent_category: category, post_count: 77)
    private_child =
      Fabricate(:private_category, parent_category: category, group: Fabricate(:group))
    topic = Fabricate(:topic, category: child)
    Fabricate(:post, topic: Fabricate(:topic, category: category))
    Fabricate(:post, topic:)
    Fabricate(:post, topic:)
    Fabricate(:post, topic:, hidden: true)
    Fabricate(:post, topic: Fabricate(:topic, category: child, visible: false))
    Fabricate(:post, topic: Fabricate(:topic, category: private_child))
    Fabricate(:post, topic: Fabricate(:topic))

    get path

    expect(response.status).to eq(200)
    expect(response.parsed_body.fetch("counts")).to eq(child.id.to_s => 2)
  end
end
