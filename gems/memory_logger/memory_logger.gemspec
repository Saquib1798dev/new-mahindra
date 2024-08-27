# Describe your gem and declare its dependencies:
Gem::Specification.new do |s|
  s.name        = "memory_logger"
  s.version     = "0.0.888"
  s.authors     = ["ShipX Developers"]
  s.email       = ["dev@shipx.in"]
  s.homepage    = "http://www.shipx.in"
  s.summary     = "memory_logger rails plugin converted to gem"
  s.description = "memory_logger rails plugin converted to gem"

  s.files = Dir["{app,config,db,lib}/**/*"] + ["MIT-LICENSE", "README.rdoc"]
  s.test_files = Dir["test/**/*"]

  s.add_dependency "rails", "~> 3.2.22.2"
end
