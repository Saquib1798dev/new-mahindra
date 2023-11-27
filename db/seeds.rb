# This file should contain all the record creation needed to seed the database with its default values.
# The data can then be loaded with the rake db:seed (or created alongside the db with db:setup).
#
# Examples:
#
#   cities = City.create([{ :name => 'Chicago' }, { :name => 'Copenhagen' }])
#   Mayor.create(:name => 'Daley', :city => cities.first)
require 'active_record/fixtures'
['yml', 'csv'].each do |type|
  puts "Loading #{type} files"
  dir = File.join(Rails.root, 'db', 'seed', type)
  files = Dir.glob(File.join(dir, "*.#{type}")).map { |f| File.basename(f, ".#{type}") }
  puts "Loading #{files.inspect}"
  ActiveRecord::Fixtures.create_fixtures(dir, files)
end
