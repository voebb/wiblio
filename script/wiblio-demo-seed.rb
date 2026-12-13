# frozen_string_literal: true

unless Rails.env.development? && ENV["WIBLIO_DEMO_SEED"] == "1" &&
         ENV["DISCOURSE_FORCE_HOSTNAME"] == "127.0.0.1" && ENV["DISCOURSE_PORT"] == "4300"
  abort "Run this seed in the local Wiblio demo container."
end

SiteSetting.disable_emails = "yes"
SiteSetting.title = "Wiblio Demo"
SiteSetting.default_locale = "de"
SiteSetting.login_required = true
SiteSetting.bypass_wizard_check = true
SiteSetting.chat_enabled = true
SiteSetting.enable_user_status = true
SiteSetting.discourse_events_enabled = true
SiteSetting.discourse_post_event_enabled = true
SiteSetting.zlb_community_enabled = true
SiteSetting.zlb_topic_type_selection_enabled = true
SiteSetting.zlb_easy_access_enabled = true
SiteSetting.zlb_imprint_enabled = true

def install_local_theme(folder)
  directory = Rails.root.join("themes", folder)
  name = JSON.parse(directory.join("about.json").read).fetch("name")
  existing = Theme.find_by(name: name)
  RemoteTheme.import_theme_from_directory(directory, theme_id: existing&.id)
end

theme = install_local_theme("wiblio")
components =
  %w[
    discotoc
    wiblio-calendar-event-hover
    wiblio-chat-bubbles
    wiblio-composer-improvements
    wiblio-status-update
    wiblio-topic-draft-confirmation
  ].map { |folder| install_local_theme(folder) }
theme.update!(child_theme_ids: components.map(&:id))
theme.set_default!

credentials_file = Rails.root.join("tmp/wiblio-demo-login.json")
credentials = credentials_file.exist? ? JSON.parse(credentials_file.read) : {}
credentials["username"] ||= "demo-mitglied"
credentials["password"] ||= SecureRandom.alphanumeric(28)
credentials["admin"] ||= { "username" => "demo-admin", "password" => SecureRandom.alphanumeric(28) }

def demo_user(login, name)
  username = login.fetch("username")
  User.find_or_create_by!(username: username) do |user|
    user.assign_attributes(
      email: "#{username}@example.com",
      name: name,
      password: login.fetch("password"),
      active: true,
      approved: true,
      trust_level: TrustLevel[1],
    )
  end
end

member = demo_user(credentials, "Demo-Mitglied")
demo_user(credentials.fetch("admin"), "Demo-Admin").grant_admin!

File.open(credentials_file, File::WRONLY | File::CREAT | File::TRUNC, 0o600) do |file|
  file.puts(JSON.pretty_generate(credentials))
end

group = Group.find_or_initialize_by(name: "demo-community")
group.update!(
  full_name: "Demo-Community",
  bio_raw: "Ein Testbereich für den aktuellen Wiblio-Stand.",
)
group.add(member) unless group.users.exists?(member.id)

def demo_category(name:, slug:, group:, parent: nil, community: false)
  category = Category.find_or_initialize_by(slug: slug, parent_category: parent)
  category.name = name
  category.user = Discourse.system_user
  category.set_permissions(group.id => :full, Group::AUTO_GROUPS[:staff] => :full)
  category.custom_fields[ZlbCommunity::COMMUNITY_GROUP_ID] = group.id if community
  category.save!
  category
end

community =
  demo_category(name: "Demo-Community", slug: "demo-community", group: group, community: true)
ZlbCommunity::SyncCommunityGroup.on_category_changed(community)

exchange = demo_category(name: "Austausch", slug: "austausch", group: group, parent: community)
demo_category(name: "Veranstaltungen", slug: "veranstaltungen", group: group, parent: community)

info = demo_category(name: "Wiblio-Info", slug: "wiblio-info", group: group)
demo_category(name: "Hilfe", slug: "hilfe", group: group, parent: info)
SiteSetting.zlb_community_nav_category = info.id

{
  "Willkommen im Austausch" =>
    "Hier können wir Wiblios Community-Dashboard, Forum und Sidebar gemeinsam ausprobieren.",
  "Welche Themen interessieren euch?" =>
    "Dieses Thema ist ein Testbeitrag für die Wiblio-Demo. Erzählt gern, was euch interessiert.",
}.each do |title, raw|
  next if Topic.exists?(title: title, category: exchange)

  PostCreator.create!(Discourse.system_user, title: title, raw: raw, category: exchange.id)
end

puts "Wiblio theme: #{theme.id} (#{components.map(&:name).join(", ")})"
puts "Community dashboard: /zlb-community/c/#{community.id}/dashboard"
puts "Member login: #{credentials_file}"
