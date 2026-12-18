# uncovered.rb SCOVERAGE_XML: lists each statement that no test ran.
File.binread(ARGV.fetch(0)).scan(/<statement\s(.*?)>/m).flatten.each do |attributes|
  next unless attributes.include?('invocation-count="0"') && !attributes.include?('ignored="true"')

  source = attributes[/source="([^"]*)"/, 1]
  start = Integer(attributes[/start="(\d+)"/, 1])
  finish = Integer(attributes[/end="(\d+)"/, 1])
  line = attributes[/line="(\d+)"/, 1]
  puts "UNCOVERED #{source}:#{line} #{File.binread(source)[start, finish - start]}"
end
