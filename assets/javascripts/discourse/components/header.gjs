const Header = <template>
  <header class="zlb-community-header" ...attributes>
    {{#if (has-block "backgroundImage")}}
      <div class="zlb-community-header__background-image">
        {{yield to="backgroundImage"}}
      </div>
    {{/if}}
    <h1 class="zlb-community-header__title qa-header-title">
      {{#if (has-block "title")}}
        {{yield to="title"}}
      {{else}}
        {{@title}}
      {{/if}}
    </h1>
    {{#if @subtitle}}
      <p class="zlb-community-header__subtitle qa-header-subtitle">
        {{@subtitle}}
      </p>
    {{/if}}
  </header>
</template>;

export default Header;
