export default function () {
  this.route("zlbCommunityNewCommunity", {
    path: "/zlb-community/new-community",
  });

  this.route("zlbCommunityDashboard", {
    path: "/zlb-community/c/:category_id/dashboard",
  });

  this.route("zlbCommunityWelcome", {
    path: "/zlb-community/c/:category_id/welcome",
  });

  this.route("zlbCommunityCalendar", {
    path: "/zlb-community/c/:category_id/calendar",
  });

  this.route("zlbCommunityLobby", {
    path: "/zlb-community/c/:category_id/event/:event_id/lobby",
  });
}
