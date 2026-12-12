# Verify the poka-yokes of a Rails app

In this tutorial, we verify the [poka-yokes](../reference/glossary.md#poka-yoke) of Acme's shop as a Rails app, whose poka-yokes write rows to a database. Along the way, we look for collisions between the processes that `pym` runs at once over that database, give each process a database of its own, compare how long [verifications](../reference/glossary.md#verification) take with one process at a time, and answer a [miss](../reference/glossary.md#miss) in a model.

This tutorial builds on [Find the defects your poka-yokes miss](find-what-your-poka-yokes-miss.md) and [Answer every kind of miss](answer-every-kind-of-miss.md). You need the `pym` that you installed in the first of them, Git, and a terminal. If you get stuck, ask on the forum, at <https://forum.setdef.com/c/pym/16>.

## Start from the Rails app

Copy the shop as this tutorial starts it, from `docs/examples/shop/rails/` in **Poka-Yoke Mutation**'s repository, and install its gems:

```sh
git clone https://github.com/setdef/PokaYokeMutation.git
cp -R PokaYokeMutation/docs/examples/shop/rails shop
cd shop
bundle install
```

The shop is a Rails app with the parts of Rails that it uses: its models, a layout, and a SQLite database. Its `Invoice` model is in `app/models/invoice.rb`. Here it is without the file's first six lines, a magic comment and the license, which `pym` counts in the line numbers it prints:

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

## Verify the poka-yokes

Make a configuration file:

```sh
pym init
```

`pym` asks two questions. The first is `Test runner (minitest or rspec) [minitest]:`, and `pym` offers `minitest`, in the brackets, because the app has a `test/` folder and no `spec/` folder. Press Enter to take it, then press Enter again to take the reporters that the second question offers. `pym` writes the file:

```text
Wrote .config/pym/config.kdl, with the test runner "minitest" and the reporters "clear-text", "progress", and "html". Every other option has its default, and pym verify reads the file.
```

Start a verification:

```sh
pym verify
```

Before the [green rabbit test](../reference/glossary.md#green-rabbit-test), `pym` prints a warning:

```text
Warning: pym leaves out 1 ERB template, which the default scope patterns match, because it doesn't make red rabbits from ERB templates. Name the files you want in scope, as in --scope "lib/**/*.rb", to choose your own.
```

Without [`scope`](../reference/pym-config-kdl.md#scope) in the configuration file, `pym` makes [red rabbits](../reference/glossary.md#red-rabbit) from the Ruby files that its default patterns match in `app/` and `lib/`, so your models are in the [scope](../reference/glossary.md#scope). The patterns also match ERB templates, such as the layout in `app/views/layouts/application.html.erb`. `pym` doesn't make red rabbits from ERB templates, so it leaves the layout out and warns you. You don't need to do anything about it in this tutorial.

The [log](../reference/glossary.md#error-proofing-verification-log) after the warning has the same parts as in the earlier tutorials. Write down the [miss rate](../reference/glossary.md#miss-rate) on its last line.

## Verify again, three times

It is normal to find this step puzzling: what you see depends on your computer, and may change each time you take the step.

Before you go on, predict: if you verify the poka-yokes three more times, with nothing changed, will the miss rate be the same each time?

To check, write this script in a new file, `bin/verify-three-times`. It runs `pym verify` three times with the `json` reporter beside `clear-text`, so that `pym` also writes each verification's log to `reports/mutation/mutation.json`, and it reads that log after each verification:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->

```ruby
# bin/verify-three-times

# Runs pym verify three times, one verification after another, with the flags
# that you give this script. After each verification, prints its miss rate,
# and the number of times that its JSON log says "database is locked": once
# for each red rabbit that a poka-yoke rejected by failing on a locked
# database.
require "open3"

started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
1.upto(3) do |verification|
  output, = Open3.capture2e("pym", "verify", "--reporters", "clear-text,json", *ARGV)
  miss_rate = output.lines.last.chomp
  locked = File.read("reports/mutation/mutation.json").scan("database is locked").size
  puts("Verification #{verification}: #{miss_rate} Rejected on a locked database: #{locked}.")
end
seconds = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
puts("The three verifications took #{seconds.round(1)} seconds.")
```

<!-- SPDX-SnippetEnd -->

Run it:

```sh
ruby bin/verify-three-times
```

After each verification, the script prints a line with its miss rate and the number after `Rejected on a locked database:`. Its last line says how long the three verifications took. Those lines aren't shown here, because they differ from one computer to another, and may differ each time you run the script.

Where processes collided, the number after `Rejected on a locked database:` isn't 0, and the miss rate may differ from one verification to the next, and from the one you wrote down. If every line shows 0, no two processes collided on your computer this time. Go on all the same: in the next section, we keep them from colliding on any computer.

Here is why they collide. `pym` runs red rabbits through your poka-yokes in several processes at once. [`concurrency`](../reference/pym-config-kdl.md#concurrency) is how many: by default, one for each processor of your computer, or one fewer on a computer with more than 4. Every one of those processes uses the one database file, `storage/test.sqlite3`. When a poka-yoke in one process writes to the file while another process holds it locked, SQLite refuses, and the poka-yoke fails with `ActiveRecord::StatementTimeout: SQLite3::BusyException: database is locked`. A poka-yoke that fails [rejects](../reference/glossary.md#rejected) the red rabbit in its process, whatever that red rabbit's [defect](../reference/glossary.md#defect). So a red rabbit that your poka-yokes would [falsely accept](../reference/glossary.md#falselyaccepted) can come out rejected, and the miss rate comes out lower than it is. Which processes write at the same moment depends on how long each takes to start and to run its poka-yokes, which differs from one verification to the next and from one computer to another.

## Give each process a database of its own

`pym` gives each process that runs your poka-yokes a number from `0` in the environment variable `PYM_WORKER`, and no two processes that run at the same moment get the same number. [Slots](../reference/processes.md#slots) has the rules. We use that number to give each process a database file of its own.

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

Minitest calls `before_setup` before each poka-yoke, and Rails loads the fixtures in the `before_setup` that `super` calls, so the fixtures go into the process's database file. Outside `pym`, `PYM_WORKER` isn't set, so `bin/rails test` still uses `storage/test.sqlite3`.

Run the script again:

```sh
ruby bin/verify-three-times
```

```text
Verification 1: Miss rate 4.55%, in the green zone. Rejected on a locked database: 0.
Verification 2: Miss rate 4.55%, in the green zone. Rejected on a locked database: 0.
Verification 3: Miss rate 4.55%, in the green zone. Rejected on a locked database: 0.
```

Notice that every line ends with `Rejected on a locked database: 0.`, and that the miss rate is the same in all three verifications. Look in the folder `storage`: beside `test.sqlite3`, it now holds a database file for each number that a process got, `test-0.sqlite3` and up, each with the `-shm` and `-wal` files that SQLite keeps beside a database.

A database name built from `PYM_WORKER` in `config/database.yml` looks like a shorter way, but on Linux and macOS most of the processes would still share one file. There, `pym` loads your app once, in a process without `PYM_WORKER`, and forks most of the processes that run your poka-yokes from it, so they keep the database that Rails read from `config/database.yml` in that process. The hook runs in each process after `pym` has set the variable, on every system. [How to verify the poka-yokes of a Rails app](../how-to/verify-a-rails-app.md) has the same hook for RSpec.

## Verify with one process at a time

Another way to keep processes from colliding is to run one at a time, so that no two of them use a database at the same moment, with the hook or without it. `--concurrency` is the flag of `concurrency`, and the script passes its flags on to `pym verify`, so with this command, `pym` runs one process at a time in each verification:

```sh
ruby bin/verify-three-times --concurrency 1
```

```text
Verification 1: Miss rate 4.55%, in the green zone. Rejected on a locked database: 0.
Verification 2: Miss rate 4.55%, in the green zone. Rejected on a locked database: 0.
Verification 3: Miss rate 4.55%, in the green zone. Rejected on a locked database: 0.
```

The miss rate is the same as with a database for each process. Compare the script's last line, how long the three verifications took, with its last line in the previous section: with one process at a time, they take longer. How much longer depends on how many processors your computer has and on what else it is doing, so the times aren't shown here. With the hook, you keep as many processes at once as `concurrency` allows, and no two of them collide.

The flag holds for that command alone: the next `pym verify` without it runs as many processes at once as before.

## Answer the miss in the model

With each process on a database of its own, no poka-yoke fails on a locked database. Start a verification:

```sh
pym verify
```

Find this entry in the log, the one red rabbit that your poka-yokes [missed](../reference/glossary.md#miss):

```text
[FalselyAccepted] EqualityOperator
app/models/invoice.rb:23:6
-       (subtotal >= DISCOUNT_THRESHOLD) ? subtotal * DISCOUNT_PERCENT / 100 : 0
+       (subtotal > DISCOUNT_THRESHOLD) ? subtotal * DISCOUNT_PERCENT / 100 : 0
Controls:
    test_a_subtotal_below_the_threshold_gets_no_discount
    test_a_subtotal_over_the_threshold_gets_ten_percent_off
    test_the_total_takes_the_discount_off_the_subtotal
```

`pym` made a red rabbit whose discount starts above $100 instead of at $100, and its three [controls](../reference/glossary.md#controls) falsely accepted it: one checks a subtotal of $60, two check $150, and none checks a subtotal of exactly $100, where `>=` and `>` give different discounts. If a miss rate came out lower before you added the hook, a poka-yoke that failed on a locked database had rejected this red rabbit.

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
-----------------------|--------------------|------------|-----------|--------------------|---------------|----------------|----------------|
                       |        % Miss rate |            |           |                    |               |                |                |
File                   | total | controlled | # rejected | # Timeout | # falsely accepted | # no controls | # CompileError | # RuntimeError |
-----------------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
All files              |  0.00 |       0.00 |         22 |         0 |                  0 |             0 |              0 |              0 |
 application_record.rb |  0.00 |       0.00 |          1 |         0 |                  0 |             0 |              0 |              0 |
 invoice.rb            |  0.00 |       0.00 |         20 |         0 |                  0 |             0 |              0 |              0 |
 line_item.rb          |  0.00 |       0.00 |          1 |         0 |                  0 |             0 |              0 |              0 |
-----------------------|-------|------------|------------|-----------|--------------------|---------------|----------------|----------------|
Miss rate 0.00%, in the green zone.
```

Your new poka-yoke rejected the red rabbit at the threshold, and your poka-yokes rejected all 22 red rabbits.

You can now verify a Rails app whose poka-yokes share a database: see when its processes collide, give each process a database of its own, and trust the miss rate that follows. In the next tutorial, [Keep the miss rate down as the code changes](keep-the-miss-rate-down.md), we keep a shop's miss rate down over a series of commits.
