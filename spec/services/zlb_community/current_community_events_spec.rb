# frozen_string_literal: true

RSpec.describe ZlbCommunity::CurrentCommunityEvents do
  fab!(:category)

  def create_event(topic:, starts_at: 30.minutes.from_now, ends_at: 2.hours.from_now)
    post = Fabricate(:post, topic:)
    event = Fabricate(:event, post:)
    Fabricate(:event_date, event:, starts_at:, ends_at:)
    event
  end

  it "returns current events in the category and subcategories" do
    subcategory = Fabricate(:category, parent_category: category)

    starting_event = create_event(topic: Fabricate(:topic, category:))
    ongoing_event = create_event(topic: Fabricate(:topic, category:), starts_at: 30.minutes.ago)
    subcategory_event =
      create_event(topic: Fabricate(:topic, category: subcategory), starts_at: 30.minutes.ago)

    _future_event =
      create_event(
        topic: Fabricate(:topic, category:),
        starts_at: 2.hours.from_now,
        ends_at: 3.hours.from_now,
      )
    _past_event =
      create_event(
        topic: Fabricate(:topic, category:),
        starts_at: 2.hours.ago,
        ends_at: 30.minutes.ago,
      )

    expect(described_class.call(category, guardian: Guardian.new)).to contain_exactly(
      starting_event,
      ongoing_event,
      subcategory_event,
    )
  end

  it "does not return events nested deeper than one subcategory level" do
    SiteSetting.max_category_nesting = 3
    subcategory = Fabricate(:category, parent_category: category)
    subsubcategory = Fabricate(:category, parent_category: subcategory)

    subcategory_event = create_event(topic: Fabricate(:topic, category: subcategory))
    _subsubcategory_event = create_event(topic: Fabricate(:topic, category: subsubcategory))

    expect(described_class.call(category, guardian: Guardian.new)).to contain_exactly(
      subcategory_event,
    )
  end

  it "selects upcoming events only from categories visible to the viewer" do
    group = Fabricate(:group)
    member = Fabricate(:user)
    group.add(member)
    restricted = Fabricate(:private_category, parent_category: category, group:)
    public_event = create_event(topic: Fabricate(:topic, category:))
    private_event = create_event(topic: Fabricate(:topic, category: restricted))

    expect(described_class.call(category, guardian: Guardian.new)).to contain_exactly(public_event)
    expect(described_class.call(category, guardian: Guardian.new(member))).to contain_exactly(
      public_event,
      private_event,
    )
  end

  it "ignores events from other categories" do
    topic = Fabricate(:topic, category: Fabricate(:category))
    create_event(topic:)

    expect(described_class.call(category, guardian: Guardian.new)).to be_empty
  end

  it "ignores closed events" do
    post = Fabricate(:post)
    event = Fabricate(:event, closed: true, post:)
    Fabricate(:event_date, event:, starts_at: 30.minutes.from_now, ends_at: 2.hours.from_now)

    expect(described_class.call(category, guardian: Guardian.new)).to be_empty
  end
end
