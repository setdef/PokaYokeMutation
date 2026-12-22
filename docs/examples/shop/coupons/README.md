# Acme's shop, with coupons

A teammate added coupons to the shop. A coupon takes a percentage off an invoice's total, after the invoice's discount. The [poka-yokes](../../../reference/glossary.md#poka-yoke) all pass, and each [miss](../../../reference/glossary.md#miss) they leave calls for a different answer.

The tutorial [Answer every kind of miss](../../../tutorials/answer-every-kind-of-miss.md) starts here, and several how-to guides take their examples from this folder.

- `lib/coupon.rb` and `lib/invoice.rb` are the `Coupon` and `Invoice` classes.
- `test/` has their poka-yokes. Run them with `bundle exec rake test`.
- `.config/pym/config.kdl` is the [configuration file](../../../reference/pym-config-kdl.md).
