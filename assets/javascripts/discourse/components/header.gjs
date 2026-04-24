const Header = <template>
  <header class="zlb-community-header" ...attributes>
    <h1 class="zlb-community-header__title">{{@title}}</h1>
    {{#if @subtitle}}
      <p class="zlb-community-header__subtitle">{{@subtitle}}</p>
    {{/if}}
  </header>
</template>;

export default Header;
