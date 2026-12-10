# Read standard input until it ends, and then send KILL to this shell's own
# group, of which this shell is still a member. Given the words of a command
# that kills the group, run it first: it kills this shell too, and when it
# can't start, the shell's own kill still comes.
while read -r _; do :; done
if [ "$#" -gt 0 ]; then "$@"; fi
kill -s KILL 0
