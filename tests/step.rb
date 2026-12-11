# Prints the "run" script of the only step of a workflow, preceded by the
# constant env values of that step as shell exports, unless the test already
# set them. Values that come from the event (${{ ... }}) are left to the test.
require "yaml"
require "shellwords"
wf = YAML.load_file(ARGV[0])
steps = wf["jobs"].values.flat_map { |j| j["steps"] }.select { |s| s["run"] }
abort "#{ARGV[0]}: expected one step with run, found #{steps.size}" unless steps.size == 1
step = steps.first
(step["env"] || {}).each do |k, v|
  next if v.to_s.include?("${{")
  puts "if [ -z \"${#{k}+x}\" ]; then export #{k}=#{Shellwords.escape(v.to_s)}; fi"
end
puts step["run"]
