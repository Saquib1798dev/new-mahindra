# Describe your gem and declare its dependencies:
Gem::Specification.new do |s|
  s.name        = "in_place_editing"
  s.version     = "0.0.888"
  s.authors     = ["Shipx Developers"]
  s.email       = ["dev@shipx.in"]
  s.homepage    = "http://www.shipx.in"
  s.summary     = "in_place_editing plugin converted to gem"
  s.description = "in_place_editing plugin converted to gem"

  s.files = Dir["{app,config,db,lib}/**/*"] + ["MIT-LICENSE", "Rakefile", "README.rdoc"]
  s.test_files = Dir["test/**/*"]

  s.add_dependency "rails", "~> 3.2.22.2"
end
