$:.push File.expand_path("../lib", __FILE__)

# Maintain your gem's version:
require "version.rb"

# Describe your gem and declare its dependencies:
Gem::Specification.new do |s|
  s.name        = "acts_as_list"
  s.version     = ActiveRecord::Acts::List::VERSION
  s.authors     = ["Shipx Developers"]
  s.email       = ["dev@shipx.in"]
  s.homepage    = "http://www.shipx.in"
  s.summary     = "vendor/plugins/acts_as_list modified to fake gem"
  s.description = "Acts as List"

  s.files = Dir["{app,config,db,lib}/**/*"] + ["Rakefile", "README"]
  s.test_files = Dir["test/**/*"]

  s.add_dependency "rails", "~> 3.2.22.2"
end
