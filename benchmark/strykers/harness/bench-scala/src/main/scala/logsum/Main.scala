package logsum

object Main {
  // The JVM can't end its process and go on running a test, so the tests replace this.
  // $COVERAGE-OFF$
  var exit: Int => Unit = System.exit
  // $COVERAGE-ON$

  def main(args: Array[String]): Unit = exit(Cli.run(args.toSeq, Cli.realStreams()))
}
