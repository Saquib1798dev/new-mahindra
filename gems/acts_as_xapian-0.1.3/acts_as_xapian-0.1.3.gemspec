Gem::Specification.new do |spec|
    # Basic gem information
    spec.name          = "acts_as_xapian"
    spec.version       = "0.1.3"
    spec.summary       = "A gem for interacting with the Xapian full text search engine. Based on the acts_as_xapian plugin."
    spec.description   = "A gem for interacting with the Xapian full text search engine. Completely based on the acts_as_xapian plugin."
    spec.authors       = ["Mike Nelson"]
    #spec.email         = "mdnelson30@gmail.com"
    #spec.homepage      = "http://github.com/mnelson/acts_as_xapian_gem"
    
    # License information (make sure you update this if needed)
    spec.license       = "MIT"
    
    # Files to include in the gem package
    spec.files         = Dir["lib/**/*", "README*", "LICENSE", "VERSION", "generators/*", "spec/*"] + ["Rakefile"]
    
    # Development dependencies
    #spec.add_development_dependency "rspec", ">= 1.2.9"
    #spec.add_development_dependency "active_record"
  
    # Runtime dependencies (add these if your gem relies on them)
    # spec.add_runtime_dependency "some_dependency", ">= 1.0"
  
    # Specify the required Ruby version (if any)
    spec.required_ruby_version = ">= 2.4.10"
  
    # Indicate that this gem is a plugin for ActiveRecord (if needed)
    #spec.add_dependency "activerecord", "~> 4.0"

    spec.add_dependency "rails", "~> 5.0.7"
    # Extra metadata (optional)
    #spec.metadata = { "homepage_uri" => spec.homepage }
  end
  