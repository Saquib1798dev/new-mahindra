namespace :test do
  desc "Run the scenario tests in test/scenarios"
  Rake::TestTask.new(:scenarios => "db:test:prepare") do |t|
    t.libs << "test"
    t.pattern = 'test/scenario/*_test.rb'
    t.verbose = true
  end
end

=begin
desc 'Test all scenarios'
task :test do
  Rake::Task["test:scenarios"].invoke   rescue got_error = true
end
=end

Rake::Task["test"].enhance do
    Rake::Task["test:scenarios"].invoke
end

