import icon from "discourse/ui-kit/helpers/d-icon";

const Card = <template>
  <article class="w-community-card {{if @href '--linked'}}" ...attributes>
    {{#if @emoji}}
      <div class="w-community-card__emoji">{{@emoji}}</div>
    {{/if}}
    {{#if @title}}
      <h3 class="w-community-card__title">{{@title}}</h3>
    {{/if}}
    <div class="w-community-card__content">{{yield to="content"}}</div>
    {{#if @href}}
      <a
        class="w-community-card__link"
        href={{@href}}
        aria-label={{@linkLabel}}
        title={{@linkLabel}}
      >{{icon "arrow-right"}}</a>
    {{/if}}
  </article>
</template>;

export default Card;
