# module WithScopeConcern
#     extend ActiveSupport::Concern
#     included do
#       # def self.with_scope(scope = {}, &block)
#       #   current_scope = all
#       #   new_scope = current_scope.merge(scope)
#       #   # Execute the block within the new scope
#       #   new_scope.instance_exec(&block)
#       # end
#       def self.with_xapian_scope(ids)
#         records = where(primary_key => ids).includes(xapian_options[:eager_load])
#         yield(records) if block_given?
#       end
#     end

#     # def self.find(*args)
#     #   if args[0] == :all
#     #     where(args[1] || {}).to_a  # Handle the find(:all) case
#     #   else
#     #     super  # Call the original method for other cases
#     #   end
#     # end
# end


#new updated xapian code
module WithScopeConcern
  extend ActiveSupport::Concern

  included do
    # Ensure with_xapian_scope accepts only Enumerable types for ids
    def self.with_xapian_scope(ids)
      raise ArgumentError, "IDs must be an Array or Enumerable" unless ids.is_a?(Enumerable)

      # Safely check if xapian_options is a hash and fetch eager_load options
      eager_load_options = if respond_to?(:xapian_options) && xapian_options.is_a?(Hash)
                             xapian_options[:eager_load]
                           end

      # Query records based on the provided ids
      records = where(primary_key => ids.map(&:to_i))

      # Apply eager loading if options are present
      records = records.includes(eager_load_options) if eager_load_options.present?

      # Yield records if a block is given, else return records
      if block_given?
        yield(records)
      else
        records
      end
    end

    # Fallback method for backward compatibility or legacy code
    def self.old_with_xapian_scope(ids)
      # Ensure xapian_options is accessible
      if respond_to?(:xapian_options) && xapian_options.is_a?(Hash)
        eager_load_option = xapian_options[:eager_load]
        records = where(primary_key => ids).includes(eager_load_option)
        
        # Yield records if a block is given
        yield(records) if block_given?
      else
        # Handle the case where xapian_options is not defined or invalid
        raise "xapian_options is not defined or not a valid hash"
      end
    end
  end
end
