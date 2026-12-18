# frozen_string_literal: true

require_relative "../support/community_access_cases"

RSpec.describe "Community review status" do
  include_context "with separately moderated communities"

  def status
    get "#{url}/review-status.json"
    expect(response.status).to eq(200)
    response.parsed_body.fetch("review")
  end

  def preloaded_queues
    get "/latest"
    expect(response.status).to eq(200)
    data = JSON.parse(Nokogiri.HTML5(response.body).at_css("script#data-preloaded").text)
    JSON.parse(data["wiblio:review-queues"]) if data.key?("wiblio:review-queues")
  end

  it "limits direct moderation page access to the assigned community" do
    sign_in(member)
    get "#{url}/moderation"
    expect(response.status).to eq(403)

    specialists.add(member)
    get "#{url}/moderation"
    expect(response.status).to eq(200)
    get "/zlb-community/c/#{other.id}/moderation"
    expect(response.status).to be_in([403, 404])
  end

  it "distinguishes no role, an empty assigned queue, and a visible child queue" do
    sign_in(member)
    expect(status).to be_nil
    expect(preloaded_queues).to be_nil
    specialists.add(member)
    expect(status).to eq(
      "can_open" => false,
      "queues" => [{ "category_id" => child.id, "pending_count" => 0 }],
    )
    Fabricate(:reviewable_queued_post_topic, category: child)
    Fabricate(:reviewable_queued_post_topic, category: root)
    Fabricate(:reviewable_queued_post_topic, category: other)
    expected = {
      "can_open" => true,
      "queues" => [{ "category_id" => child.id, "pending_count" => 1 }],
    }
    expect(status).to eq(expected)
    expect(preloaded_queues).to eq(root.id.to_s => expected)
    get "#{url}/dashboard.json"
    expect(response.parsed_body.dig("community", "review")).to eq(expected)
    specialists.remove(member)
    expect(status).to be_nil
    expect(preloaded_queues).to be_nil
  end

  it "omits private children and excludes other communities even for staff" do
    secret = Fabricate.build(:category, parent_category: root, user: Discourse.system_user)
    secret.set_permissions(mods.id => :full)
    secret.save!
    CategoryModerationGroup.create!(group: specialists, category: secret)
    specialists.add(member)
    Fabricate(:reviewable_queued_post_topic, category: secret)
    sign_in(member)
    expect(status.fetch("queues").pluck("category_id")).to eq([child.id])
    expect(preloaded_queues).to eq(root.id.to_s => status)
    link_community(child, specialists, members.id => :full)
    sign_in(admin)
    expect(status).to be_nil
    mods.add(admin)
    specialists.add(admin)
    expect(status.fetch("queues").pluck("category_id")).to match_array([root.id, secret.id])
    queues = preloaded_queues
    expect(queues.fetch(root.id.to_s)).to eq(status)
    expect(queues.fetch(child.id.to_s).fetch("queues").pluck("category_id")).to eq([child.id])
    sign_in(outsider)
    get "#{url}/review-status.json"
    expect(response.status).to be_in([403, 404])
  end
end
