# lib/require_if_not_loaded.rb
module RequireIfNotLoaded
    def self.require_if_not_loaded(file, class_or_module_name)
        # Check if the constant (class or module) is already defined
        unless Object.const_defined?(class_or_module_name)
            require file
        end
    end
end  