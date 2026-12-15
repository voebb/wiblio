export default {
  resource: "admin.adminPlugins.show",
  path: "/plugins",
  map() {
    this.route("wiblio-permissions", { path: "permissions" });
  },
};
