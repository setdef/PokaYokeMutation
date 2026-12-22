# Acme's shop, as a Rails app

The shop's invoices and line items are Rails models here, in a SQLite database. The app has only the parts of Rails that the shop uses: its models, a layout, and the database.

The tutorial [Verify the poka-yokes of a Rails app](../../../tutorials/verify-a-rails-app.md) starts here, and gives each process that `pym` runs a database of its own.

- `app/models/` has the `Invoice` and `LineItem` models.
- `test/models/` has their [poka-yokes](../../../reference/glossary.md#poka-yoke), which read the rows in `test/fixtures/`.
- `test/test_helper.rb` is where the tutorial gives each process its database.
