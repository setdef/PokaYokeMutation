# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/shared_kernel/verification/project/search_path"
require "rbconfig"

module PokaYokeMutation
  # The PATH that the project's processes start with: the one that a person
  # started `pym` with, without the folder of the app's Ruby, which Fledge's
  # launcher puts first on the PATH of the app.
  class SearchPathTest < Minitest::Test
    SearchPath = SharedKernel::Verification::Project::SearchPath
    OWN = "/app/bin"
    private_constant(:SearchPath, :OWN)

    parallelize_me!

    def test_the_apps_folder_is_left_out_when_it_is_first
      assert_equal(path("/opt/ruby/bin", "/usr/bin"), without_own(OWN, "/opt/ruby/bin", "/usr/bin"))
    end

    def test_a_path_that_starts_with_another_folder_stays_as_it_is
      assert_equal(path("/opt/ruby/bin", OWN, ""), without_own("/opt/ruby/bin", OWN, ""))
    end

    def test_only_the_first_of_two_entries_for_the_apps_folder_is_left_out
      assert_equal(path(OWN, "/usr/bin"), without_own(OWN, OWN, "/usr/bin"))
    end

    def test_a_path_with_the_apps_folder_alone_becomes_empty
      assert_empty(without_own(OWN))
    end

    def test_an_environment_without_a_path_gives_an_empty_one
      assert_empty(SearchPath.of({}, own_folder: OWN))
    end

    def test_the_bytes_and_the_encoding_of_a_path_that_isnt_valid_stay
      kept = SearchPath.of(environment(path(OWN, "/caf\xE9")), own_folder: OWN)

      assert_equal(["/caf\xE9", Encoding::UTF_8], [kept, kept.encoding])
    end

    def test_the_apps_folder_is_that_of_the_ruby_that_runs_the_process
      env = environment(path(RbConfig::CONFIG["bindir"], "/usr/bin"))

      assert_equal("/usr/bin", SearchPath.of(env))
    end

    def test_a_process_is_started_with_the_path_that_it_is_given
      assert_equal(environment("/usr/bin"), SearchPath.environment("/usr/bin"))
    end

    def test_a_process_is_started_with_the_path_that_it_inherits_when_it_is_given_none
      assert_empty(SearchPath.environment(nil))
    end

    private def without_own(*folders)
      SearchPath.of(environment(path(*folders)), own_folder: OWN)
    end

    private def path(*folders)
      folders.join(File::PATH_SEPARATOR)
    end

    private def environment(path)
      { PATH: path }.transform_keys(&:to_s)
    end
  end
end
