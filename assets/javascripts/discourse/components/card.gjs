import icon from "discourse/ui-kit/helpers/d-icon";

const Card = <template>
  <article class="zlb-community-card {{if @href '--linked'}}" ...attributes>
    {{#if @emoji}}
      <div class="zlb-community-card__emoji">{{@emoji}}</div>
    {{/if}}
    {{#if @title}}
      <h3 class="zlb-community-card__title">{{@title}}</h3>
    {{/if}}
    <div class="zlb-community-card__content">{{yield to="content"}}</div>
    {{#if @href}}
      <a
        class="zlb-community-card__link"
        href={{@href}}
        aria-label={{@linkLabel}}
        title={{@linkLabel}}
      >{{icon "arrow-right"}}</a>
    {{/if}}
  </article>
</template>;

export default Card;
