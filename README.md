# Wiblio plugin

This plugin enables community group features for Discourse. It also adds an age checkbox to the invitation redemption form to confirm an age of 18+ years.

Wiblio is a fork of [ZLB Community](https://github.com/voebb/zlb-community),
originally developed by bitcrowd and the ZLB Community contributors. The Git
history records both the original contributions and the ongoing Wiblio work.

The Wiblio demo uses the plugin ID `wiblio` with the existing community routes
and data keys.

## Development

The plugin requires the Discourse app around it for local development.

### Setup

1. [Set up Discourse for local development](https://meta.discourse.org/t/set-up-a-local-discourse-development-environment/182882)
2. Clone this repo into the `discourse/plugins/wiblio` folder
3. Migrate the database including migrations from plugins: `LOAD_PLUGINS=1 bin/rake db:migrate`
4. Make sure the plugin is enabled in `admin/plugins`

### Tests

From the root of the `discourse` repo, run:

- `bin/rspec [<plugins/wiblio/path-to-spec-files>]` to run Ruby tests
- `bin/qunit [<path-to-tests>]` to run JavaScript tests

Visit http://localhost:4200/tests to run JavaScript acceptance tests in the browser.

#### System tests

To run system tests in a headfull browser for debugging, set `PLAYWRIGHT_HEADLESS=0`.

### Linting & Formatting

From the root of the `discourse` repo, run:

- `bin/lint plugins/wiblio` for linting
- `bin/lint --fix plugins/wiblio` for formatting

### Styleguide

Enable the plugin in Discourse's admin UI: "Styleguide enabled".
Then the styleguide is available at http://localhost:4200/styleguide for admin users.

## Demo installation

Install this plugin in place of `zlb-community` in the Wiblio demo checkout.
Use matching branches of [the Wiblio theme](https://github.com/enstef/wiblio-theme)
and this plugin. The `demo-baseline` branches record the original tested setup.
