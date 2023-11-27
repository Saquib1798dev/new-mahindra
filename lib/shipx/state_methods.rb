module StateMethods
  def self.included(base)
    base.extend ClassMethods
  end

  module ClassMethods
    def define_state_methods(states = [:created], field_name=:state)
      states.each do |s|
        define_method("#{s}?") { send(field_name) == s.to_s }
      end
    end
  end
end
