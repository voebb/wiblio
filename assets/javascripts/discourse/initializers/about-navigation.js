export default {
  name: "wiblio-about-navigation",

  initialize(container) {
    const settings = container.lookup("service:site-settings");
    document.documentElement.classList.toggle(
      "w-hide-about",
      settings.zlb_community_enabled && settings.wiblio_hide_about_page
    );
  },
};
