module WithScopeConcern
    extend ActiveSupport::Concern
    included do
      # def self.with_scope(scope = {}, &block)
      #   current_scope = all
      #   new_scope = current_scope.merge(scope)
      #   # Execute the block within the new scope
      #   new_scope.instance_exec(&block)
      # end
      def self.with_xapian_scope(ids)
        records = where(primary_key => ids).includes(xapian_options[:eager_load])
        yield(records) if block_given?
      end
    end

    # def self.find(*args)
    #   if args[0] == :all
    #     where(args[1] || {}).to_a  # Handle the find(:all) case
    #   else
    #     super  # Call the original method for other cases
    #   end
    # end
end
  
  