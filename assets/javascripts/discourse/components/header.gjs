const Header = <template>
  <header class="w-community-header" ...attributes>
    {{#if (has-block "backgroundImage")}}
      <div class="w-community-header__background-image">
        {{yield to="backgroundImage"}}
      </div>
    {{/if}}
    <div class="w-community-header__titles">
      <h1 class="w-community-header__title qa-header-title">
        <span class="w-community-highlighted-title">
          {{#if (has-block "title")}}
            {{yield to="title"}}
          {{else}}
            {{@title}}
          {{/if}}
        </span>
      </h1>
      {{#if @subtitle}}
        <p class="w-community-header__subtitle qa-header-subtitle">
          <span class="w-community-highlighted-title">
            {{@subtitle}}
          </span>
        </p>
      {{/if}}
      {{yield to="actions"}}
    </div>
  </header>
</template>;

export default Header;
