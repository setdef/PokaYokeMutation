# frozen_string_literal: true

# What a system's terminal is, and how Ctrl-C is typed at it, for the programs
# in this folder, which stand in for a terminal. `rake test` doesn't load it.
module Terminal
  # Where Ctrl-C goes: to the foreground process group, whose leader the
  # test starts this program as.
  def self.open
    Signal.trap("INT") { nil }
  end

  # The system makes the signal pending in every process of the group
  # before kill returns, and a process takes a pending signal at the latest
  # as its next system call returns, before it can see `settled`. So once
  # kill returns, a process that ends on its own never got it.
  def self.ctrl_c(_pids)
    Process.kill(:INT, -Process.getpgrp)
  end
end

# On Windows, a console, which every process attached to it shares, and
# which Ctrl-C reaches in all of them but those that began a process group.
module Console
  SYNCHRONIZE = 0x0010_0000
  THREADS = 4
  WAIT_SECONDS = 60
  ENTRY = 28
  # ALLOC_CONSOLE_MODE_NO_WINDOW, for AllocConsoleWithOptions.
  NO_WINDOW = 2
  # The functions that return a handle, which is as wide as a pointer. The
  # rest return a BOOL or a DWORD, 32 bits wide.
  HANDLES = %w[CreateToolhelp32Snapshot OpenThread].freeze
  private_constant(:SYNCHRONIZE, :THREADS, :WAIT_SECONDS, :ENTRY, :NO_WINDOW, :HANDLES)

  # A thread that the Ctrl-C started, which didn't end in time.
  class Unsettled < StandardError; end

  # A console that Windows didn't make.
  class Unmade < StandardError; end

  # A console of its own, so the Ctrl-C reaches no process but this one and
  # its children, with Ctrl-C on, which a process whose parent turned it off
  # doesn't start with.
  def self.open
    require("fiddle")
    call("FreeConsole")
    allocate
    call("SetConsoleCtrlHandler", nil, 0)
  end

  # A console with no window. Where Windows Terminal is the default terminal,
  # AllocConsole hands each new console's window to the session's Windows
  # Terminal, which every process that opens a console in the session shares,
  # and waits for it to take the window: 0.2 to 1.4 seconds a console with 24
  # at once, and as long as Windows Terminal takes when it is busy or stuck.
  # A console with no window has no window to hand over, took 12 to 43
  # milliseconds with 24 at once, and Ctrl-C reaches its processes all the
  # same. AllocConsoleWithOptions comes with Windows 11 24H2 and Windows
  # Server 2025.
  def self.allocate
    options = Fiddle::Pointer.to_ptr([NO_WINDOW, 0, 0].pack("l2sx2"))
    result = Fiddle::Pointer.malloc(4, Fiddle::RUBY_FREE)
    status = call("AllocConsoleWithOptions", options, result)
    raise(Unmade, "AllocConsoleWithOptions failed with HRESULT #{status}.") if status.nonzero?
  end

  # Windows delivers a Ctrl-C to each process on a thread that it creates
  # there, in no order across processes, and returns from
  # GenerateConsoleCtrlEvent without waiting for any of them. It creates the
  # thread in a process that ignores Ctrl-C too, and that thread calls no
  # handler. The thread is there by the time the call returns, so once
  # every thread that the children have then, and didn't have before, has
  # ended, the Ctrl-C has done all it will do in them.
  def self.ctrl_c(pids)
    # This process ignores the Ctrl-C, so it lives to see it end. Its
    # children started with Ctrl-C on, which they keep.
    call("SetConsoleCtrlHandler", nil, 1)
    # A handle to each thread keeps its ID from going to a new thread.
    before = threads(pids).to_h { |id| open_thread(id) }
    # CTRL_C_EVENT, for every process on the console.
    call("GenerateConsoleCtrlEvent", 0, 0)
    delivered = threads(pids) - before.keys
    delivered.each { |id| wait_for_thread(id) }
  ensure
    before&.each_value { |handle| call("CloseHandle", handle) }
  end

  # The IDs of the threads of the processes +pids+, as the system lists them.
  def self.threads(pids)
    snapshot = call("CreateToolhelp32Snapshot", THREADS, 0)
    entry = Fiddle::Pointer.malloc(ENTRY, Fiddle::RUBY_FREE)
    ids = []
    each_entry(snapshot, entry) do |id, owner|
      ids << id if pids.include?(owner)
    end
    ids
  ensure
    call("CloseHandle", snapshot)
  end

  # Yields each thread's ID and its process's ID, from a THREADENTRY32 that
  # the system fills in again for each thread in +snapshot+.
  def self.each_entry(snapshot, entry)
    entry[0, 4] = [ENTRY].pack("L")
    found = call("Thread32First", snapshot, entry)
    until found.zero?
      yield(*entry[8, 8].unpack("L2"))
      entry[0, 4] = [ENTRY].pack("L")
      found = call("Thread32Next", snapshot, entry)
    end
  end

  # The thread +id+ and a handle to it, which can wait for it to end.
  def self.open_thread(id)
    [id, call("OpenThread", SYNCHRONIZE, 0, id)]
  end

  # Waits until the thread +id+ has ended, if it hasn't already.
  def self.wait_for_thread(id)
    _, handle = open_thread(id)
    return if handle.zero?

    ended = call("WaitForSingleObject", handle, WAIT_SECONDS * 1000).zero?
    raise(Unsettled, "A thread that the Ctrl-C started didn't end.") unless ended
  ensure
    call("CloseHandle", handle) if handle&.nonzero?
  end

  def self.call(name, *arguments)
    types = arguments.map { |argument| argument.is_a?(Integer) ? Fiddle::TYPE_INTPTR_T : Fiddle::TYPE_VOIDP }
    result = HANDLES.include?(name) ? Fiddle::TYPE_INTPTR_T : Fiddle::TYPE_INT
    Fiddle::Function.new(Fiddle.dlopen("kernel32")[name], types, result).call(*arguments)
  end
end

TERMINAL = { true => Terminal, false => Console }[Process.respond_to?(:setpgid)]
