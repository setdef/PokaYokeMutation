# frozen_string_literal: true

# The Fiddle that Ruby installed with itself, which the suite's bundle doesn't
# hold. From Ruby 4.0 Fiddle is a bundled gem, so a process inside a bundle
# that doesn't list it can't `require` it, and loads it from where Ruby
# installed it instead.
module RubyFiddle
  # The folders of the newest Fiddle among the gems that Ruby installed, or
  # none when Ruby installed it as a default gem.
  def self.require_paths
    folder = File.join(Gem.default_dir, "specifications")
    names = Dir.glob("fiddle-*.gemspec", base: folder)
    fiddles = names.filter_map { |name| Gem::Specification.load(File.join(folder, name)) }
    fiddles.select! { |specification| specification.name == "fiddle" }
    fiddles.max_by(&:version)&.full_require_paths || []
  end

  # Loads it, without the warning that Ruby gives when a process inside a
  # bundle loads a bundled gem that the bundle doesn't list.
  def self.load
    $LOAD_PATH.unshift(*(require_paths - $LOAD_PATH))
    verbose = $VERBOSE
    $VERBOSE = nil
    require("fiddle")
  ensure
    $VERBOSE = verbose
  end
end
