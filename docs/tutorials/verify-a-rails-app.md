# Verify the poka-yokes of a Rails app

![Pym, the red rabbit, drives a small steam locomotive past a green lamp, pulling three cars that each carry one barrel, banded in red, yellow, or green.](../images/barrel-train.webp)

In this tutorial, we verify the [poka-yokes](../reference/glossary.md#poka-yoke) of Acme's shop as a Rails app, whose poka-yokes write rows to a database. We give each process that `pym` runs a database of its own, see the same [miss rate](../reference/glossary.md#miss-rate) in one [verification](../reference/glossary.md#verification) after another, and answer a [miss](../reference/glossary.md#miss) in a model.

This tutorial builds on [Find the defects your poka-yokes miss](find-what-your-poka-yokes-miss.md) and [Answer every kind of miss](answer-every-kind-of-miss.md). You need the `pym` that you installed in the first of them, Git, and a terminal. If you get stuck, ask on the forum, at <https://forum.setdef.com/c/pym/16>.

## Start from the Rails app

Open a terminal in the folder where you cloned **Poka-Yoke Mutation**'s repository for the first tutorial. If you don't have a clone, make one:

```sh
git clone https://github.com/setdef/PokaYokeMutation.git
```

Copy the shop as this tutorial starts it, from `docs/examples/shop/rails/` in the clone, and install its gems:

```sh
cp -R PokaYokeMutation/docs/examples/shop/rails shop-rails
cd shop-rails
bundle install
```

The shop is a Rails app with the parts of Rails that it uses: its models, a layout, and a SQLite database. Its `Invoice` model is in `app/models/invoice.rb`. Here it is without the file's first eight lines, a magic comment and the license, which `pym` counts in the line numbers it prints:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

```ruby
# app/models/invoice.rb
# What a customer owes Acme's shop for one order: its line items, in cents, a
# discount once the subtotal reaches a threshold, and the day it is due.
class Invoice < ApplicationRecord
  DISCOUNT_THRESHOLD = 100_00
  DISCOUNT_PERCENT = 10
  private_constant(:DISCOUNT_THRESHOLD, :DISCOUNT_PERCENT)

  has_many :line_items

  # The sum of each line item's price times its quantity.
  def subtotal
    line_items.sum { |item| item.price * item.quantity }
  end

  # What the invoice takes off a subtotal at or over the threshold.
  def discount
    (subtotal >= DISCOUNT_THRESHOLD) ? subtotal * DISCOUNT_PERCENT / 100 : 0
  end

  # The subtotal less the discount.
  def total
    subtotal - discount
  end

  # Whether the invoice is past due on +today+.
  def overdue?(today)
    today > due_on
  end
end
```

<!-- SPDX-SnippetEnd -->

Its poka-yokes are in `test/models/invoice_test.rb` and `test/models/line_item_test.rb`. Each poka-yoke of an amount adds line items to an invoice with `create!`, so it writes rows to the database. `config/database.yml` lists one database file for the poka-yokes, `storage/test.sqlite3`, as in a new Rails app.

Have Rails load the schema into the database and run the poka-yokes:

```sh
bin/rails db:test:prepare test
```

On Windows, type `ruby bin/rails` in place of `bin/rails`, here and in the rest of the tutorial. Rails makes `storage/test.sqlite3`, loads the schema into it, and runs the poka-yokes, which pass:

```text
7 runs, 7 assertions, 0 failures, 0 errors, 0 skips
```

## Write the configuration file

Run `pym init`:

```sh
pym init
```

`pym` asks two questions. The first is `Test runner (minitest or rspec) [minitest]:`, and `pym` offers `minitest`, in the brackets, because the app has a `test/` folder and no `spec/` folder. Press Enter to take it, then press Enter again to take the reporters that the second question offers. `pym` writes the file:

```text
Wrote .config/pym/config.kdl, with the test runner "minitest" and the reporters "clear-text", "progress", and "html". Every other option has its default, and pym verify reads the file.
```

On Windows, `pym` can't make red rabbits from the app's ERB template, so add this line to `.config/pym/config.kdl`, which leaves the template out:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

```kdl
scope "app/**/*.rb" "lib/**/*.rb"
```

<!-- SPDX-SnippetEnd -->

## Give each process a database of its own

`pym` runs several processes at once, and poka-yokes that write to one database at the same moment can make each other fail. So before we verify, we give each process a database file of its own, named for the number that `pym` puts in the process's environment variable `PYM_WORKER`.

Open `test/test_helper.rb` in your editor, and add a method `before_setup` after `fixtures :all`. The change is shown as Git shows one: add the lines that start with `+`, without the `+`. The lines that start with a space are already in the file, around the place where you add them:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

```diff
--- test/test_helper.rb
+++ test/test_helper.rb
     # Loads every fixture of test/fixtures into the database.
     fixtures :all
+
+    # Connects a process that pym started to a database file named for its
+    # PYM_WORKER, and loads the schema into that file, before the process's
+    # first poka-yoke and before Rails loads the fixtures.
+    def before_setup
+      worker = ENV.fetch("PYM_WORKER", nil)
+      database = "storage/test-#{worker}.sqlite3"
+      if worker && ActiveRecord::Base.connection_db_config.database != database
+        settings = ActiveRecord::Base.connection_db_config.configuration_hash
+        ActiveRecord::Base.establish_connection(settings.merge(database:))
+        ActiveRecord::Migration.suppress_messages { load(Rails.root.join("db/schema.rb")) }
+      end
+      super
+    end
   end
 end
```

<!-- SPDX-SnippetEnd -->

Minitest calls `before_setup` before each poka-yoke. `PYM_WORKER` is set only in the processes that `pym` starts, so your poka-yokes use `storage/test.sqlite3` as before when you run them yourself. Check that they still pass:

```sh
bin/rails test
```

```text
7 runs, 7 assertions, 0 failures, 0 errors, 0 skips
```

[How to verify the poka-yokes of a Rails app](../how-to/verify-a-rails-app.md) has the same hook for RSpec, and [How to give each process its own database, port, or files](../how-to/keep-processes-apart.md) says what goes wrong when processes share one.

## Verify the poka-yokes

Start a verification:

```sh
pym verify
```

The [log](../reference/glossary.md#error-proofing-verification-log) has the same parts as in the earlier tutorials, and ends with the miss rate:

```text
Miss rate 22.86%, in the yellow zone.
```

On Windows, where we left the template out, it is 3.57%, in the green zone.

Now look in the folder `storage`. Beside `test.sqlite3`, it holds a database file for each number that a process got: `test-0.sqlite3`, `test-1.sqlite3`, and so on. How many there are depends on how many processors your computer has.

Verify again, without changing anything:

```sh
pym verify
```

Notice that the miss rate is the same. No process touched another's database, so each [red rabbit](../reference/glossary.md#red-rabbit) got the same result as before.

## Answer the miss in the model

Find this entry in the log, the one red rabbit of the models that your poka-yokes missed:

```text
[FalselyAccepted] EqualityOperator
app/models/invoice.rb:25:6
-       (subtotal >= DISCOUNT_THRESHOLD) ? subtotal * DISCOUNT_PERCENT / 100 : 0
+       (subtotal > DISCOUNT_THRESHOLD) ? subtotal * DISCOUNT_PERCENT / 100 : 0
Controls:
    test_a_subtotal_below_the_threshold_gets_no_discount
    test_a_subtotal_over_the_threshold_gets_ten_percent_off
    test_the_total_takes_the_discount_off_the_subtotal
```

`pym` made a red rabbit whose discount starts above $100 instead of at $100, and its three [controls](../reference/glossary.md#controls) falsely accepted it: one checks a subtotal of $60, two check $150, and none checks a subtotal of exactly $100, where `>=` and `>` give different discounts.

A customer whose order comes to exactly $100 would pay full price with that defect. The code is right, and poka-yokes run it, so the [countermeasure](../reference/glossary.md#countermeasure) is to implement a poka-yoke at the threshold. In `test/models/invoice_test.rb`, add the poka-yoke that this change shows:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

```diff
--- test/models/invoice_test.rb
+++ test/models/invoice_test.rb
   test "a subtotal below the threshold gets no discount" do
     assert_equal(0, invoice(40_00, 20_00).discount)
   end
 
+  test "a subtotal at the threshold gets ten percent off" do
+    assert_equal(10_00, invoice(60_00, 40_00).discount)
+  end
+
   test "a subtotal over the threshold gets ten percent off" do
```

<!-- SPDX-SnippetEnd -->

Before you verify again, predict what the log says about the red rabbit at the threshold. Then check:

```sh
pym verify
```

The entry for the red rabbit at the threshold is gone, and the log ends with the table and the miss rate:

```text
------------------------|---------------------|------------|-----------|--------------------|---------------|----------------|----------------|
                        |         % Miss rate |            |           |                    |               |                |                |
File                    |  total | controlled | # rejected | # Timeout | # falsely accepted | # no controls | # CompileError | # RuntimeError |
------------------------|--------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
All files               |  20.00 |       0.00 |         28 |         0 |                  0 |             7 |              0 |              0 |
 models                 |   0.00 |       0.00 |         28 |         0 |                  0 |             0 |              0 |              0 |
  application_record.rb |   0.00 |       0.00 |          1 |         0 |                  0 |             0 |              0 |              0 |
  invoice.rb            |   0.00 |       0.00 |         25 |         0 |                  0 |             0 |              0 |              0 |
  line_item.rb          |   0.00 |       0.00 |          2 |         0 |                  0 |             0 |              0 |              0 |
 views                  | 100.00 |     100.00 |          0 |         0 |                  0 |             7 |              0 |              0 |
  layouts               | 100.00 |     100.00 |          0 |         0 |                  0 |             7 |              0 |              0 |
   application.html.erb | 100.00 |     100.00 |          0 |         0 |                  0 |             7 |              0 |              0 |
------------------------|--------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
Miss rate 20.00%, in the green zone.
```

Your new poka-yoke rejected the red rabbit at the threshold, and your poka-yokes rejected all 28 red rabbits of the models. The seven misses left are in the row of the layout, `application.html.erb`: `pym` makes red rabbits from the Ruby in an ERB template's tags too, and no poka-yoke of the shop renders the layout, so none of the seven has controls. On Windows, your table has only the rows of the models, and your miss rate is 0.00%.

You can now verify the poka-yokes of a Rails app, with a database for each process, and answer a miss in its models. In the next tutorial, [Keep the miss rate down as the code changes](keep-the-miss-rate-down.md), we keep a shop's miss rate down over a series of commits.
