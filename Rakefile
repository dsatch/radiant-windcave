require "rake/testtask"

Rake::TestTask.new(:test) do |t|
  t.libs << "test" << "lib"
  t.pattern = "test/radiant_windcave/**/*_test.rb"
  t.warning = false
end

# The engine inside Radiant, with the membership manager.
Rake::TestTask.new("test:rails") do |t|
  t.libs << "test" << "lib"
  t.pattern = "test/rails/**/*_test.rb"
  t.warning = false
end

task default: [:test, "test:rails"]
