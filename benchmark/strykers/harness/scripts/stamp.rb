# stamp.rb RAW STAMPED: copies standard input byte for byte to RAW, and each line (ended by \n or \r) to STAMPED with the time it arrived.
raw_path, stamped_path = ARGV
raw = File.open(raw_path, "wb")
stamped = File.open(stamped_path, "wb")
raw.sync = stamped.sync = true
$stdin.binmode
pending = "".b
begin
  while (chunk = $stdin.readpartial(65_536))
    raw.write(chunk)
    pending << chunk
    while (line = pending.slice!(/\A[^\r\n]*[\r\n]/n))
      stamped.write(format("%.3f\t", Time.now.to_f), line)
    end
  end
rescue EOFError
  nil
end
stamped.write(format("%.3f\t", Time.now.to_f), pending, "\n") unless pending.empty?
