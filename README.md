# Wiblio Community

This plugin enables community group features for Discourse. It also adds an age checkbox to the invitation redemption form to confirm an age of 18+ years.

Wiblio is a fork of [ZLB Community](https://github.com/voebb/zlb-community),
originally developed by bitcrowd and the ZLB Community contributors. The Git
history records both the original contributions and the ongoing Wiblio work.

The plugin ID is `wiblio`. Under **Admin → Plugins → Wiblio → Settings**, search
for the displayed setting name in English or German. The existing
`zlb_community_*` keys and `/zlb-community/` URLs still work, so existing
settings, links and integrations continue to use the same identifiers.

## Create a community

Enable Discourse category group moderation, then choose the groups under
**Groups allowed to create Wiblio communities**
(`zlb_community_creation_allowed_groups`). Site administrators can also use **Create community** in the
sidebar. Enter the community name to open its new dashboard.

The form creates a member group, a community with a welcome message, and
three starter sections for discussion, questions, and events. It also creates
a private **Moderation** section and its own moderation group. That group
moderates the parent and its four sections. The creator owns both groups.
Add regular members to the member group and moderators to the moderation
group in the normal Discourse group interface.

Moderators of the community root become Discourse owners of its member
group. They can manage its members and get the normal group inbox access.
This assignment is one-way. Owning the member group does not make someone
a moderator, and moderating only a child does not confer ownership.

Remove the person's last root moderation assignment first to end this role.
Wiblio then restores their prior membership. Existing manual owners keep
their roles. Discourse records changes in the group's history.

Use dedicated manual groups and give the moderator group read access to
the root. Keep the member group separate from moderation, trust grants
and category permissions outside the community. On first installation
over an older version, reconcile existing assignments once with
`bin/rails runner 'ZlbCommunity::ModeratorOwnership.sync_all!'`.

A community can have up to nine direct subcategories, including the private
moderation section. A new community starts with four, leaving five slots.
Moving a category into a community uses one slot. Editing a category keeps
the count unchanged.

Each section starts with a published welcome topic. Dashboard tiles link
directly to sections, ordered by visible post count. Expand the category
list in the forum to see post counts and access shared documents. Counts
refresh on opening and after a new topic or reply. They include the welcome
post but exclude category descriptions and posts in the parent forum.

## Manage an existing community

Open **Manage community** in the dashboard header. The button appears at
the bottom right on desktop and below the title on mobile. Site
admins and moderators of that community's root category have access. Enable
category group moderation and keep separate manual member and moderator
groups. Use a dedicated member group with no elevated site permissions.

| Area | Scope |
| --- | --- |
| Categories | Edit name, color, icon and emoji of the root and directly moderated children. On creation choose community members and moderators, or moderators only. The server derives groups from the root. Existing permissions stay intact. |
| Cover image | Select JPEG, PNG or WebP up to 10 MB. Preview the centered 3∶1 crop. The server re-encodes the JPEG and checks dashboard access on each read. Reset restores the site default. |
| Emojis | Add or delete up to 50 emojis for posts and category chats in this community. |
| Members | Invite an existing Wiblio username. The account receives a 14-day invitation on its next page load. Acceptance rechecks the inviter, group mapping and entry blocks. Site sign-in stays separate. |
| Remove | End the membership or also block future entry. The account and other memberships stay active. Website admins receive an in-app notification. People without another community get guidance and a link to the forum. |
| Block new joins | Only site admins can set or lift a central block. A central block preserves existing memberships and applies independently of local blocks. Lifting a block does not enroll anyone. |

Use **Wrench → Community moderation** on an ordinary post to lock editing,
rebuild HTML, reset a bump or schedule automatic closure. A change of author
affects a single post and requires another eligible member who can see it.
Site staff accounts are excluded from transfers. The first post also offers
a topic timestamp change. This moves all replies with the topic and caps
their dates at the current time. These actions appear in the staff log.

Expand **Moderation history** to see the last 20 Wiblio actions on the post.
When reviews exist, follow the links to the review queue for the selected
topic. Discourse handles flag review, dismissal, claims, wiki mode, notices
and translations. Localizing requires content localization to be enabled.
The same category check applies to each additional posting right. Private
messages, system posts and unrelated forums are outside the extension.

For regression checks run the request specs in
`spec/requests/community_management_spec.rb` with the plugin loaded in
the Discourse test environment.

## Community emojis

Open **Manage community → Emojis**, choose a PNG, JPEG or WebP up to 2 MB,
and enter a shortcode such as `reading_owl`. The client preserves the aspect
ratio and transparency on a square canvas of at most 128 pixels. The server
validates and re-encodes the PNG. Site admins and root moderators can add
and remove emojis. Disabling the site emoji setting hides this feature.

Open the emoji picker in a post, chat message or chat reaction. The group
icon at the bottom of the sidebar opens **Community emojis**. Search by
name or type `:reading_owl:` in a message. The current topic, draft or
category channel determines the collection. Direct subcategories share
the parent collection unless they have their own community.

In direct chats the server checks the memberships of all participants,
including people who muted the chat. Each shared community gets its own
heading. The picker adds the image ID to ambiguous shortcodes, for example
`:reading_owl~42:`. A new conversation needs a saved chat channel before
the picker can check its participants. A chat reaction carries an opaque
image ID. Chat validates the collection again when adding a reaction.

The plugin stores images in the plugin store and checks dashboard access
for each list and image request. Names must be unique within the community
and cannot shadow existing site emojis. The shortcode stays in the text.
Moving a topic resolves it against the destination community. Deleting an
emoji leaves the shortcode visible until the name is used again. Removing
the community link clears the collection. Profile status, private forum
messages, site favorites, email and category icons use the standard
Discourse emoji set. The plugin never registers a community upload as
a site emoji.

## Checking community permissions

The plugin evaluates each action for the current Discourse guardian and a
specific target. Assign roles with the existing group and category settings.
The dashboard, post menu, MCP and admin assistant use the same decisions.

| Action | Target | Result in `wiblio_check_community_access` |
| --- | --- | --- |
| `community.create` | Account | `can_open_creation` and, with category moderation enabled, `can_create_community` |
| `community.default` | Account | `is_default_community` for the selected community |
| `lobby.join` | Community | `can_join_lobby` for its permanent event |
| `community.view` | Community | `community_access` |
| `community.manage` | Community | `can_manage` |
| `category.edit` | Community and category | `categories[].can_edit` |
| `post.moderate_local` | Visible post in this community | `post.can_manage_community_post` |

Pass `category_id` for the community. Add `post_id` to check a particular
post. The response omits `post` when no ID is supplied. Only site admins can
supply another user's `username`. Results describe the selected account,
and the caller's own visibility still limits the lookup.

For example, someone who moderates a single subcategory can have local post
tools there while `can_manage` and `can_edit` remain false. The existing
`can_moderate` flag describes general moderation. Never use it to authorize
a category edit. Each write checks its own prerequisites and MCP scope.

### Creation, landing page and lobby

The creation grant comes from the configured groups or site administration.
Preview and creation also require category moderation. A valid name is still
required. After waiting for the name lock, Wiblio checks the current account
and settings again before creating either group.

The landing page selects the first visible membership by category ID.
A moderated community is a fallback when category moderation is enabled.
Site staff keep the forum home page. The access report only says whether
the selected community is the landing page for that account.

The permanent lobby requires a member or site administrator with access to
the private community, private event, visible post and open chat channel.
The dashboard, welcome page and direct URL all check the configured host
and require the calendar plugin to be enabled. Moving a topic keeps its event
registered and prevents the new location from treating it as ordinary chat.
A separately linked child community has its own lobby. Ordinary event chats keep their
own routes. The access report returns no lobby event or channel identifiers.

### Logos and shared files

The access report uses the installed plugins' own policies for the selected
account. Unavailable integrations return `false`. No invitation links, QR
data, file names, document contents or cloud credentials are included.

| Action | Report field | What it checks |
| --- | --- | --- |
| `logo.use` | `can_use_logo` | Access to the named community logo editor |
| `logo.generate_qr` | `can_generate_qr` | Permission to manage a QR invitation for this community |
| `logo.create_invitation` | `can_create_qr_invitation` | The QR policy, a dedicated member group and a positive invitation limit |
| `handout.read` | `post.can_read_handout` | Read access to the original post and the presence of a protected handout |
| `office.modify_post` | `post.can_modify_office_post` | A configured Office plugin and its editing policy for the selected post |

Supply `post_id` for the last two fields. A re-share does not grant access
to the original. A separately linked child community owns its own handouts.
An account that only moderates a child category can have Office edit
rights there without access to the parent community's protected handouts.
The Office check is local. It does not contact Nextcloud, verify a share,
or grant an MCP client permission to edit files. Invitations still require
a request from the acting account and are subject to rate limits.

### Inspect permissions as an administrator

Open **Admin → Plugins → Wiblio → Check permissions** at
`/admin/plugins/wiblio/permissions`. Choose the account, community and
action. For local checks, select the category. A post, topic or pending
review requires its internal ID. A post number within a topic is not a
post ID. The inspector uses the existing permission registry and the
same visible community and post scopes as MCP.

The result includes a management link and guidance on what to check.
No memberships, settings or claims change. The inspection never opens a
Nextcloud document or issues a QR invitation. An allowed action can
still have additional input, quota or version checks when it runs.
Only site admins can request this page or its data. A change to any
selection clears the previous result.


### Review queues and assignments

The community sidebar lists categories with a direct moderation assignment.
Staff retain their general Discourse queue. A zero appears beside the
dashboard when Discourse has no review page available yet. Once the page
is available, each category with pending cases links to its own Discourse
filter. If all queues are empty, a single link with a zero remains.

| Question | Check |
| --- | --- |
| Who is responsible for a category? | `review.sidebar` gives `categories[].assigned_reviewer` for local moderation assignments. |
| Who has review access? | `review.queue` gives `categories[].can_review` including staff. This works even before the first case arrives. |
| Can I claim a topic or decide a case? | `review.claim` and `review.decide` check the specific target. The server verifies the claim, available action and case version when acting. |
| Which assignments are visible? | `assignments.list` checks access to the community. Discourse Assign filters individual topics and posts. |
| Can I change this assignment? | `assignments.change_topic` and `assignments.change_post` require a discoverable topic, a visible target and permission from Assign. Supply `post_id` for `post.can_assign` in the access report. |

The sidebar counts pending items in Discourse's native category view.
`wiblio_list_community_reviewables` reports `pending_count` across all
pages of its own supported flags and queued posts. These numbers can differ.
The ordinary access report contains no counts or case data. A separately
linked child community has its own queue and assignments.

### Who can change membership?

`is_group_owner` reports the actual owner flag on the linked group. An
owner can manage regular group membership through Discourse. Community
management and site-wide blocks require separate permissions. Manually
granted ownership survives removal from the community moderator group.

`member_operations` lists the actions available to the selected account
in this community. The management dialog receives only the web actions.

| Where | Operations | Required access |
| --- | --- | --- |
| Management dialog | `invite`, `remove`, `ban` | Community management and a dedicated member group |
| Management dialog | `unblock` | Community management for that community |
| Management dialog | `block_all`, `unblock_all` | Site administrator with community management access |
| MCP membership tool | `add_direct`, `remove_direct` | Community visibility and Discourse group editing rights. The group must not grant category moderation. |

An invitation requires acceptance. A confirmed direct change uses
`mcp:wiblio:members:write` and takes effect immediately. The server
rechecks permissions when processing a change and when accepting an
invitation. A listed action can still fail for a specific person, for
example if they have a join block or are a protected group owner.

### Extending the checks

Developers can find the action definitions in
[PermissionRegistry](app/services/zlb_community/permission_registry.rb) and
the checks in [Permissions](app/services/zlb_community/permissions.rb).
Add a role or target regression case in
[the permission tests](spec/services/zlb_community/permissions_spec.rb)
before extending a rule.

## Community administration over MCP

This plugin registers community tools on Discourse's built-in MCP server
when that extension API is available.

| Tool | Purpose |
| --- | --- |
| `wiblio_list_communities` | List accessible communities with a cursor. |
| `wiblio_get_community` | Read a community and its visible subcategories. |
| `wiblio_check_community_access` | Check category rights for your own account. A site administrator can check another account by username. |
| `wiblio_list_community_assignments` | List active assignments on visible topics and posts in a community and its direct subcategories, with a topic cursor. Requires Discourse Assign. |
| `wiblio_set_community_assignment` | Assign or unassign a visible topic or post. Requires Discourse Assign. |
| `wiblio_set_community_membership` | Add or remove one existing account in the community's member group. |
| `wiblio_list_community_reviewables` | List pending flags and queued posts in the community's moderated categories. |
| `wiblio_set_community_review_claim` | Claim a review topic for yourself or release your own manual claim. |
| `wiblio_resolve_community_reviewable` | Approve a queued post or ignore a flag using the current review version. |
| `wiblio_list_mcp_activity` | Read site-wide MCP activity and metrics as a website administrator. |
| `wiblio_find_site_settings` | Find Discourse settings by name, description, area or plugin. |
| `wiblio_preview_community` | Validate a name and show the planned groups, categories and starter topics. |
| `wiblio_create_community` | Apply the same provisioning operation as the web form. |

In Discourse's MCP settings, enable the capabilities and grant
`mcp:wiblio:read` for listing, reading, checking access and previewing,
`mcp:wiblio:write` for creation, `mcp:wiblio:assignments:write` for changing
assignments, and `mcp:wiblio:members:write` for managing membership. The
review queue uses `mcp:moderation:read`. Taking a claim, releasing it and
making a decision use `mcp:wiblio:moderation:write`. The client also requests `mcp:profile:read`
during OAuth authorization.
Every write tool requires `confirm_change: true`.

Assignment changes use the same permission checks, notifications and
tracking posts as Discourse Assign's web interface. Assignment listings omit notes.
Supply the current user or group as `expected_assignee`, or `null` for
an unassigned target. Supply a new `assignee` to assign or reassign, or
`null` to remove the assignment and its note. Each assignee has an
`assignee_type` of `user` or `group` and an `assignee_label` with its exact
username or group name. Omit `post_number` for a topic assignment. A request
leaves the record untouched when the requested assignee is already in place.
If the current assignee differs from the expected one, read the latest
assignments before deciding whether to retry.

Membership changes take a community category ID, an existing username, and
the desired `member` value. The tool resolves the group's ID from the
community and applies the same edit permissions as the Discourse group
interface. Group owners and groups used for category moderation are
protected. The result reports the current membership and whether it changed.

The moderation queue covers pending flagged and queued posts from the
community and direct subcategories the caller moderates. It returns review
links, versions, supported action IDs and topic claims. Each claim reports
whether it belongs to the caller and whether it is automatic. When the site's
claiming setting is optional or required, use `wiblio_set_community_review_claim`
with `claimed: true` to take the topic or `claimed: false` to release your
manual claim. The claim covers all review items for the same topic. Read the
case with `discourse_get_reviewable` or open the review link before confirming
a decision. The resolver supports `approve_post` and `ignore_and_do_nothing`.
The native review path enforces the current version, topic claims and
action availability. Private messages and account review are outside the
queue's scope.

The activity tool requires website administration and the separate
`mcp:wiblio:audit:read` scope. It uses the report behind the Admin MCP
activity page and returns activity metadata and first-page metrics.
The tool requires Core support for filtering without internal identifiers.
Search matches usernames, client names and tool names. Results omit raw
targets, request IDs, and OAuth client identifiers. Dates follow the site's
calendar. Pass `next_cursor` as `cursor` with the returned `start_date`,
`end_date` and the same filters to continue through earlier records.

Website administrators can find settings with `wiblio_find_site_settings`
or read exact names with `discourse_list_site_settings`. Both require
`mcp:site-settings:read`. Search follows the account language unless the
client supplies a locale such as `de`. The output includes Discourse's
current and default values, setting type and editability.

To apply a confirmed change, call Discourse's `discourse_update_site_setting`
with `mcp:site-settings:write`, the exact name, the current value as
`expected_current_value` and `confirm_change: true`. Use `set` with a
new value, or `reset_to_default` to restore the native default.
Discourse validates the change and reports the before and after values.

In the local VM preview the resource and endpoint are both
`http://127.0.0.1:4600/mcp`. Connect with a Streamable HTTP MCP
client that supports OAuth and use the exact resource URL.

## Development

The plugin requires the Discourse app around it for local development.

### Setup

1. [Set up Discourse for local development](https://meta.discourse.org/t/set-up-a-local-discourse-development-environment/182882)
2. Clone this repo into the `discourse/plugins/wiblio` folder
3. Migrate the database including migrations from plugins: `LOAD_PLUGINS=1 bin/rake db:migrate`
4. Select **Enable Wiblio** in `/admin/plugins/wiblio/settings`.

### Optional admin assistant

The Wiblio admin assistant requires Discourse AI with the native `AdminAssistant`
and its tool groups. The integration stays inactive on Discourse 2026.11,
which provides the earlier assistant API. The community and Office features
work independently of the assistant.

Enable direct messages in Chat for the admin-only agent to show the assistant
in the admin sidebar. The button opens the existing direct chat in a drawer
over the current page. Community creation stays in the regular sidebar.
Wiblio tools require a private conversation with the authorized administrator.

### Tests

From the root of the `discourse` repo, run:

- `bin/rspec [<plugins/wiblio/path-to-spec-files>]` to run Ruby tests
- `bin/qunit [<path-to-tests>]` to run JavaScript tests

Visit http://localhost:4200/tests to run JavaScript acceptance tests in the browser.

#### System tests

To run system tests in a headfull browser for debugging, set `PLAYWRIGHT_HEADLESS=0`.

The standard CI checks that the dashboard opens the composer without
`wiblio-topic-type-selection`. The same dashboard spec checks the topic type modal
when the optional plugin is installed and loaded alongside Wiblio.

### Linting & Formatting

From the root of the `discourse` repo, run:

- `bin/lint plugins/wiblio` for linting
- `bin/lint --fix plugins/wiblio` for formatting

### Styleguide

Enable the separate **Styleguide** plugin in the Discourse admin UI.
Then the styleguide is available at http://localhost:4200/styleguide for admin users.

## Demo installation

Install this plugin in place of `zlb-community` in the Wiblio demo checkout.
Use matching branches of [the Wiblio theme](https://github.com/voebb/discourse-theme-wiblio)
and this plugin. The `demo-baseline` branches record the original tested setup.
