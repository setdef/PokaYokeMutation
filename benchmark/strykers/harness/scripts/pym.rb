# Runs pym from its source in this repository, as its Fledge app runs it (packaging/app/main.rb), in the project
# folder given first: pym verifies the project in the folder where it starts.
project = ARGV.shift
pym_root = File.expand_path("../../../..", __dir__)
$LOAD_PATH.unshift(File.join(pym_root, "lib"))
Dir.chdir(project)
load(File.join(pym_root, "packaging", "app", "main.rb"))
