# Acme's shop, with an invoice

An invoice adds up its line items, takes ten percent off from $100 up, and says whether it is overdue. Its three [poka-yokes](../../../reference/glossary.md#poka-yoke) pass, and they miss some [defects](../../../reference/glossary.md#defect).

The tutorial [Find the defects your poka-yokes miss](../../../tutorials/find-what-your-poka-yokes-miss.md) starts here.

- `lib/invoice.rb` is the `Invoice` class.
- `test/invoice_test.rb` has its poka-yokes. Run them with `bundle exec rake test`.
