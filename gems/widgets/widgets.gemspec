# Describe your gem and declare its dependencies:
Gem::Specification.new do |s|
  s.name        = "widgets"
  s.version     = "0.0.888"
  s.authors     = ["Shipx Developers"]
  s.email       = ["dev@shipx.in"]
  s.homepage    = "http://www.shipx.in"
  s.summary     = "Convert rails widgets plugin to widgets gem"
  s.description = "Convert rails widgets plugin to widgets gem"

  s.files = Dir["{app,config,db,lib}/**/*"] + ["MIT-LICENSE", "Rakefile", "README"]
  s.test_files = Dir["test/**/*"]

  s.add_dependency "rails", "~> 5.0.7" #changed
end
