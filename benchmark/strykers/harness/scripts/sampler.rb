# sampler.rb ROOT_PID OUT_DIR: samples the memory of ROOT_PID and its descendants every 0.1 s until ROOT_PID ends.
# Writes timeline.tsv (time, process count, summed RSS and PSS in KiB) and processes.tsv (each process's peak RSS and PSS).
root, dir = ARGV
root = Integer(root)

def slurp(path)
  File.binread(path)
rescue SystemCallError
  nil
end

peak_rss = {}
peak_pss = {}
cmd = {}
first = {}
last = {}
File.open(File.join(dir, "timeline.tsv"), "w") do |timeline|
  timeline.puts "time\tprocesses\trss_kib\tpss_kib"
  while File.exist?("/proc/#{root}")
    now = Time.now.to_f
    parent = {}
    Dir.children("/proc").grep(/\A\d+\z/).each do |pid|
      stat = slurp("/proc/#{pid}/stat")
      next if stat.nil? || stat.empty?

      parent[Integer(pid)] = Integer($1) if stat =~ /\)\s+\S+\s+(\d+)/
    end
    inside = { root => true }
    grew = true
    while grew
      grew = false
      parent.each do |pid, ppid|
        next if inside[pid] || !inside[ppid]

        inside[pid] = true
        grew = true
      end
    end
    rss_sum = pss_sum = count = 0
    inside.each_key do |pid|
      status = slurp("/proc/#{pid}/status")
      next if status.nil? || status.empty?
      next unless status =~ /^VmRSS:\s+(\d+)/

      rss = Integer($1)
      pss = (slurp("/proc/#{pid}/smaps_rollup").to_s =~ /^Pss:\s+(\d+)/) ? Integer($1) : rss
      rss_sum += rss
      pss_sum += pss
      count += 1
      key = [pid, first[pid] ||= now]
      cmd[key] ||= slurp("/proc/#{pid}/cmdline").to_s.tr("\0", " ").sub(/\s+\z/, "")[0, 400]
      peak_rss[key] = rss if peak_rss[key].nil? || rss > peak_rss[key]
      peak_pss[key] = pss if peak_pss[key].nil? || pss > peak_pss[key]
      last[key] = now
    end
    timeline.write(format("%.3f\t%d\t%d\t%d\n", now, count, rss_sum, pss_sum))
    sleep 0.1
  end
end
File.open(File.join(dir, "processes.tsv"), "w") do |processes|
  processes.puts "pid\tfirst_seen\tlast_seen\tpeak_rss_kib\tpeak_pss_kib\tcommand"
  cmd.keys.sort_by { |pid, _| first[pid] }.each do |key|
    pid = key.first
    processes.write(format("%s\t%.3f\t%.3f\t%d\t%d\t%s\n", pid, first[pid], last[key], peak_rss[key], peak_pss[key], cmd[key]))
  end
end
