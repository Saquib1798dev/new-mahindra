module ActiveSupport
  module Testing
    module Declarative
      # pending_test "description of test" do
      #   ...
      # end
      def pending_test(name, &block)
        test(name) do
         # puts "\nPENDING: #{name} (in #{eval('"#{__FILE__}:#{__LINE__}"', block.binding)})"
        end
      end
    end
  end
end
