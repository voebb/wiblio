const Card = <template>
  <article class="zlb-community-card" ...attributes>
    {{#if @emoji}}
      <div class="zlb-community-card__emoji">{{@emoji}}</div>
    {{/if}}
    {{#if @title}}
      <h3 class="zlb-community-card__title">{{@title}}</h3>
    {{/if}}
    <div class="zlb-community-card__content">{{yield to="content"}}</div>
  </article>
</template>;

export default Card;
