export default function () {
  this.route("zlbCommunityDashboard", {
    path: "/zlb-community/c/:category_id/dashboard",
  });
  this.route("zlbCommunityWelcome", {
    path: "/zlb-community/c/:category_id/welcome",
  });
}
