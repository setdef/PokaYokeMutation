package logsum

import java.io.{ByteArrayOutputStream, PrintStream}
import org.scalatest.BeforeAndAfterEach
import org.scalatest.funspec.AnyFunSpec

class MainSpec extends AnyFunSpec with BeforeAndAfterEach {
  private val exit = Main.exit
  private var exitCode: Option[Int] = None

  override def beforeEach(): Unit = {
    Main.exit = code => exitCode = Some(code)
  }

  override def afterEach(): Unit = {
    Main.exit = exit
    exitCode = None
  }

  describe("main") {
    it("runs the program on the arguments and sets the exit code") {
      val stdout = new ByteArrayOutputStream()
      Console.withOut(new PrintStream(stdout, true, "UTF-8")) {
        Main.main(Array("--help"))
      }
      assert(stdout.toString("UTF-8").contains("Usage: logsum"))
      assert(exitCode == Some(0))
    }

    it("sets a failing exit code") {
      val stderr = new ByteArrayOutputStream()
      Console.withErr(new PrintStream(stderr, true, "UTF-8")) {
        Main.main(Array.empty)
      }
      assert(stderr.toString("UTF-8").contains("no file given"))
      assert(exitCode == Some(2))
    }
  }
}
