# Acme's shop, with a late fee

An invoice gets a week of grace after its due day, and then paying costs $5 more. The late fee's two [poka-yokes](../../../reference/glossary.md#poka-yoke) pass, and they miss [defects](../../../reference/glossary.md#defect) that your editor can show you.

The tutorial [See red rabbits while you write poka-yokes](../../../tutorials/see-red-rabbits-while-you-write.md) starts here.

- `lib/invoice.rb` is the `Invoice` class, with `late_fee` at its end.
- `test/invoice_test.rb` has its poka-yokes. Run them with `bundle exec rake test`.
- `.config/pym/config.kdl` is the [configuration file](../../../reference/pym-config-kdl.md).
