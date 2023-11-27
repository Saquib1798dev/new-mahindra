# Describe your gem and declare its dependencies:
Gem::Specification.new do |s|
  s.name        = "pending_test"
  s.version     = "0.0.888"
  s.authors     = ["Shipx Developers"]
  s.email       = ["dev@shipx.in"]
  s.homepage    = "http://www.shipx.in"
  s.summary     = "pending_test plugin converted to gem"
  s.description = "pending_test plugin converted to gem"

  s.files = Dir["{lib}/**/*"] + ["MIT-LICENSE"]
  s.test_files = Dir["test/**/*"]

  s.add_dependency "rails", "~> 3.2.22.2"

end
