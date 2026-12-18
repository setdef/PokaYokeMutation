package logsum

import org.scalatest.funspec.AnyFunSpec
import StatusText.*

class StatusTextSpec extends AnyFunSpec {
  describe("describeStatus") {
    it("adds the standard text to a known code") {
      for ((code, text) <- STATUS_TEXT) {
        assert(describeStatus(code.toString) == s"$code $text")
      }
    }

    it("spells out a few codes") {
      assert(describeStatus("200") == "200 OK")
      assert(describeStatus("201") == "201 Created")
      assert(describeStatus("204") == "204 No Content")
      assert(describeStatus("206") == "206 Partial Content")
      assert(describeStatus("301") == "301 Moved Permanently")
      assert(describeStatus("302") == "302 Found")
      assert(describeStatus("304") == "304 Not Modified")
      assert(describeStatus("400") == "400 Bad Request")
      assert(describeStatus("401") == "401 Unauthorized")
      assert(describeStatus("403") == "403 Forbidden")
      assert(describeStatus("404") == "404 Not Found")
      assert(describeStatus("429") == "429 Too Many Requests")
      assert(describeStatus("500") == "500 Internal Server Error")
      assert(describeStatus("502") == "502 Bad Gateway")
      assert(describeStatus("503") == "503 Service Unavailable")
      assert(describeStatus("504") == "504 Gateway Timeout")
    }

    it("leaves an unknown code alone") {
      assert(describeStatus("418") == "418")
    }
  }
}
