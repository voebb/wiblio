const Header = <template>
  <header class="zlb-community-header" ...attributes>
    {{#if (has-block "backgroundImage")}}
      <div class="zlb-community-header__background-image">
        {{yield to="backgroundImage"}}
      </div>
    {{/if}}
    <div class="zlb-community-header__titles">
      <h1 class="zlb-community-header__title qa-header-title">
        <span class="zlb-community-highlighted-title">
          {{#if (has-block "title")}}
            {{yield to="title"}}
          {{else}}
            {{@title}}
          {{/if}}
        </span>
      </h1>
      {{#if @subtitle}}
        <p class="zlb-community-header__subtitle qa-header-subtitle">
          <span class="zlb-community-highlighted-title">
            {{@subtitle}}
          </span>
        </p>
      {{/if}}
    </div>
  </header>
</template>;

export default Header;
