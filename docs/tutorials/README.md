# Tutorials

![Pym, the red rabbit, leaps along five stepping stones across a pond, toward a green pennant on the far bank.](../images/stepping-stones.webp)

Each tutorial is a lesson in **Poka-Yoke Mutation**: you follow its steps on Acme's shop, an example Ruby project, and learn `pym` by using it. The tutorials are a series. Take them in this order the first time, since each builds on earlier ones, and says which.

1. **[Find the defects your poka-yokes miss](find-what-your-poka-yokes-miss.md).** We install `pym`, write its configuration file, and verify the [poka-yokes](../reference/glossary.md#poka-yoke) of the shop's `Invoice`. We read the log in a terminal and in a browser, strengthen a poka-yoke until the [miss rate](../reference/glossary.md#miss-rate) is in the green [zone](../reference/glossary.md#zone), implement another for code that none runs, and see `pym` pull the [andon](../reference/glossary.md#andon) cord. It builds on no other tutorial.
2. **[Answer every kind of miss](answer-every-kind-of-miss.md).** We verify the poka-yokes of the coupons that a teammate added to the shop, and answer each [miss](../reference/glossary.md#miss) with what it calls for: a stronger poka-yoke, less code, or a [deviation permit](../reference/glossary.md#deviation-permit) with the team's reason. It builds on the first tutorial.
3. **[Verify the poka-yokes of a Rails app](verify-a-rails-app.md).** We verify the shop as a Rails app whose poka-yokes write to a database, give each process that `pym` runs a database of its own, and answer a miss in a model. It builds on the first and second tutorials.
4. **[Keep the miss rate down as the code changes](keep-the-miss-rate-down.md).** Over a series of commits, we set the team's zones and `andon`, have a script fail the build when `pym` pulls the andon cord, answer the pull, and have `pym` reuse the results it stored in earlier [verifications](../reference/glossary.md#verification). It builds on the first and second tutorials.
5. **[See red rabbits while you write poka-yokes](see-red-rabbits-while-you-write.md).** In Visual Studio Code, with Stryker Mutator's extension starting `pym serve stdio`, we write a poka-yoke for a new method while the editor shows its [red rabbits](../reference/glossary.md#red-rabbit) at their lines. It builds on the first tutorial.

Each tutorial starts from a folder under [`docs/examples/shop/`](../examples/shop/README.md) in Poka-Yoke Mutation's repository that holds the shop as that tutorial starts it. So with `pym` installed, you can start any tutorial fresh from its folder, and start it over whenever you like.

If you get stuck, ask on the [Poka-Yoke Mutation forum](https://forum.setdef.com/c/pym/16), and say which tutorial and which step you were on.

To get a task done in your own project, see the [How-to guides](../how-to/README.md) instead.
