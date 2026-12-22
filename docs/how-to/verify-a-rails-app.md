# How to verify the poka-yokes of a Rails app

![Pym, the red rabbit, couples a hose to the last of three small locomotives. Each stands on its own track, with its own water tank and hose.](../images/engines-and-tanks.webp)

This guide starts with a Rails app whose [poka-yokes](../reference/glossary.md#poka-yoke) pass under `bin/rails test` or `bundle exec rspec`. It ends with a [verification](../reference/glossary.md#verification) of the app's code in which each process that runs your poka-yokes has a database of its own. The examples come from Acme's shop as a Rails app: `app/models/invoice.rb`, with Minitest poka-yokes in `test/models/invoice_test.rb`, on the SQLite database that `rails new` sets up.

## Check that the scope covers `app/`

When you leave [`scope`](../reference/pym-config-kdl.md#scope) out, `pym` makes [red rabbits](../reference/glossary.md#red-rabbit) from the Ruby files and the ERB templates in `lib/` and `app/`, so your models, controllers, jobs, and views are in [scope](../reference/glossary.md#scope) without a setting. If you set `scope` yourself, include `app/**/*.rb`, and `app/**/*.erb` for your views:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```kdl
scope "app/**/*.rb" "app/**/*.erb" "lib/**/*.rb"
```
<!-- SPDX-SnippetEnd -->

`pym` makes a view's red rabbits from the Ruby in its tags. Their [controls](../reference/glossary.md#controls) are the poka-yokes that render the view, so in an app whose poka-yokes don't render views, each of them has [no controls](../reference/glossary.md#nocontrols).

On Windows, `pym` can't make red rabbits from ERB templates, and it stops with exit status 2 when one is in scope, the default scope included. There, set `scope` without your views, as in `scope "app/**/*.rb" "lib/**/*.rb"`. [Leave ERB templates out on Windows](choose-the-files.md#leave-erb-templates-out-on-windows) has the message and other patterns.

## Give each process a database of its own

`pym` runs red rabbits through your poka-yokes in several processes at once, as many as [`concurrency`](../reference/pym-config-kdl.md#concurrency) says. When every process uses the one SQLite database listed in `config/database.yml`, they collide. When poka-yokes in several processes write at the same moment, one process holds SQLite's write lock. Meanwhile, poka-yokes that write in the other processes fail with `SQLite3::BusyException: database is locked`, and each poka-yoke that fails that way [rejects](../reference/glossary.md#rejected) the red rabbit in its process, whatever that red rabbit's defect. Your [miss rate](../reference/glossary.md#miss-rate) then comes out lower than it is, by a count that changes from one verification to the next. [What a collision does to a verification](keep-processes-apart.md#what-a-collision-does-to-a-verification) has the reasons.

`pym` sets the environment variable `PYM_WORKER`, in each process that runs your poka-yokes, to a slot number from `0` that no other process holds at the same moment. Connect each process to a database named for its slot, in a hook that runs before each poka-yoke. [Slots](../reference/processes.md#slots) has the variable's rules.

### With Minitest

Add `before_setup` to `ActiveSupport::TestCase` in `test/test_helper.rb`:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```ruby
# test/test_helper.rb
ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    parallelize(workers: :number_of_processors)
    fixtures :all

    # Connects this process to a database of its own, named for its slot,
    # and loads the schema into it once, before Rails loads the fixtures.
    def before_setup
      worker = ENV.fetch("PYM_WORKER", nil)
      database = "storage/test-#{worker}.sqlite3"
      if worker && ActiveRecord::Base.connection_db_config.database != database
        settings = ActiveRecord::Base.connection_db_config.configuration_hash
        ActiveRecord::Base.establish_connection(settings.merge(database:))
        ActiveRecord::Migration.suppress_messages { load(Rails.root.join("db/schema.rb")) }
      end
      super
    end
  end
end
```
<!-- SPDX-SnippetEnd -->

Outside `pym`, `PYM_WORKER` is unset, so `bin/rails test` uses `storage/test.sqlite3` as before. You can keep `parallelize`: while `pym` runs red rabbits through your poka-yokes, it runs each test itself, so Rails doesn't start its parallel workers.

Write the hook as `before_setup`, ending with `super`. A `setup` block with the same lines runs too late:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```ruby
# test/test_helper.rb, in the class ActiveSupport::TestCase, in place of
# before_setup

# Wrong: Rails loads the fixtures before a setup block runs, into
# storage/test.sqlite3, so the process's database has none of them.
setup do
  # The lines of before_setup, without its super.
end
```
<!-- SPDX-SnippetEnd -->

A poka-yoke that counts on a fixture then fails on your unchanged code. That is a [false alarm](../reference/glossary.md#false-alarm) in the [green rabbit test](../reference/glossary.md#green-rabbit-test), and `pym` ends the verification with status 2.

### With rspec-rails

Add a `before(:suite)` hook to `spec/rails_helper.rb`:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```ruby
# spec/rails_helper.rb
RSpec.configure do |config|
  config.before(:suite) do
    worker = ENV.fetch("PYM_WORKER", nil)
    if worker
      settings = ActiveRecord::Base.connection_db_config.configuration_hash
      ActiveRecord::Base.establish_connection(settings.merge(database: "storage/test-#{worker}.sqlite3"))
      ActiveRecord::Migration.suppress_messages { load(Rails.root.join("db/schema.rb")) }
    end
  end
end
```
<!-- SPDX-SnippetEnd -->

### `PYM_WORKER` in `config/database.yml`

A database named for `PYM_WORKER` in `config/database.yml` looks like the shorter fix, and on Linux and macOS it leaves the processes sharing one database:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```yaml
# config/database.yml
# Wrong where Ruby has fork: Rails reads this file once, in the process that
# pym forks the others from, which has no slot.
test:
  <<: *default
  database: storage/test<%= ENV["PYM_WORKER"] %>.sqlite3
```
<!-- SPDX-SnippetEnd -->

Where Ruby has `fork`, `pym` loads your app once, in a process without `PYM_WORKER`, and forks the green rabbit test's process and each red rabbit's process from it. Rails has read `config/database.yml` by then, so every forked process uses `storage/test.sqlite3`. The hooks in [With Minitest](#with-minitest) and [With rspec-rails](#with-rspec-rails) read the slot after the fork, and work on every system.

### If you can't change the test helper

Run one process at a time: set `concurrency` to 1, or give `-c 1` on the command line. No two processes then use the database at the same moment, and the verification takes longer.

## Run the verification and check for collisions

Run `pym verify` with the `json` reporter, then count the red rabbits that failed on a locked database:

```sh
pym verify --reporters clear-text,json
grep -o 'database is locked' reports/mutation/mutation.json | wc -l
```

A count of 0 means that no two processes collided over the database. The clear-text log lists only the misses, so it can't show a red rabbit rejected by a collision. [Check whether your processes collide](keep-processes-apart.md#check-whether-your-processes-collide) has a second check, at one process.

While `pym` runs, the hook makes a file in `storage/` for each slot that a process uses, `storage/test-0.sqlite3` and up, beside the `storage/test.sqlite3` that `bin/rails test` uses. You can leave the files there: each process loads the schema into its file again when it connects, and Git ignores them, because the `.gitignore` that `rails new` writes lists `/storage/*`.

## A test class that includes `ActiveSupport::Testing::Isolation`

Rails runs each test of a class that includes `ActiveSupport::Testing::Isolation` in a separate process. Where Ruby has `fork`, as on Linux and macOS, Rails forks that process, and `pym` runs red rabbits through those tests like any other. Where Ruby can't fork, as on Windows, or where the environment variable `NO_FORK` is set, Rails starts a new Ruby process for each test, which loads your code without the red rabbit. `pym` then prints the class's name and stops the verification with status 2.

Either verify on Linux or macOS, or leave the class's file out of the poka-yokes that `pym` runs. List in [`minitest.test-files`](../reference/pym-config-kdl.md#minitesttest-files) the folders that hold your other poka-yokes. With the isolated class in `test/boot/`:

<!-- SPDX-SnippetBegin -->
<!-- SPDX-License-Identifier: MIT-0 -->
<!-- SPDX-SnippetCopyrightText: 2026 setdef -->
```kdl
minitest {
    test-files "test/models/**/*_test.rb" "test/controllers/**/*_test.rb" "test/integration/**/*_test.rb"
}
```
<!-- SPDX-SnippetEnd -->

[Test classes that Rails runs in a new process](../reference/processes.md#test-classes-that-rails-runs-in-a-new-process) has the rule, and [How to choose the poka-yokes `pym` runs](choose-the-poka-yokes.md) has more on `minitest.test-files`.

## Related pages

- [How to give each process its own database, port, or files](keep-processes-apart.md), for a port, a folder, or a service that your poka-yokes share.
- [The processes that run your poka-yokes](../reference/processes.md), for how `pym` starts each process on each system.
