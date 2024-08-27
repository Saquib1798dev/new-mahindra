
# Describe your gem and declare its dependencies:
Gem::Specification.new do |s|
  s.name        = "ym4r_gm"
  s.version     = "0.0.888"
  s.authors     = ["Shipx Developers"]
  s.email       = ["dev@shipx.in"]
  s.homepage    = "http://www.shipx.in"
  s.summary     = "y4r_mg plugin converted to gem"
  s.description = "y4r_mg plugin converted to gem"

  s.files = Dir["{app,config,db,lib}/**/*"] + ["MIT-LICENSE", "README.md", "Rakefile"]
  s.test_files = Dir["test/**/*"]

  s.add_dependency "rails", "~> 3.2.22.2"

end
