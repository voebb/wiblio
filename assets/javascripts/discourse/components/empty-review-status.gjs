import didInsert from "@ember/render-modifiers/modifiers/did-insert";

// The sidebar only renders links, but Discourse denies access until the first review.
function disableLink(element) {
  const link = element.closest("a");
  if (link) {
    link.removeAttribute("href");
    link.setAttribute("role", "link");
    link.setAttribute("aria-disabled", "true");
  }
}

export default <template>
  <span hidden {{didInsert disableLink}}></span>
</template>
