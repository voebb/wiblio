import didInsert from "@ember/render-modifiers/modifiers/did-insert";
import didUpdate from "@ember/render-modifiers/modifiers/did-update";
import { avatarUrl } from "discourse/lib/avatar-utils";

function prepareProfile(element, [template]) {
  const profile = element
    .closest(".directory-table__row")
    ?.querySelector(".group-member .user-info");

  if (!profile) {
    return;
  }

  for (const link of profile.querySelectorAll("a[data-user-card]")) {
    link.removeAttribute("data-user-card");
  }

  const avatar = profile.querySelector(".user-image img.avatar");
  if (avatar && template) {
    avatar.src = avatarUrl(template, avatar.clientWidth || 100);
  }
}

export default <template>
  <span
    hidden
    {{didInsert prepareProfile @outletArgs.member.avatar_template}}
    {{didUpdate
      prepareProfile
      @outletArgs.member.avatar_template
      @outletArgs.member.username
    }}
  ></span>
</template>
