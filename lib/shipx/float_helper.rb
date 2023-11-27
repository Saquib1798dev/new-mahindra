module FloatHelper
  def self.included(base)
    base.send :extend, ClassMethods
  end

  module ClassMethods
    def floatify(*column_names)
      column_names.each do |column_name|
        define_method(column_name) do
          db_value = read_attribute(column_name)
          return nil if db_value.blank?
          allow_float_quantity? ? db_value.to_f.round(3) : db_value.to_i
        end
    
        define_method("float_allowed_for_#{column_name}?") do 
          value = read_attribute(column_name).to_f
          return if value == value.to_i
          if !allow_float_quantity?
            errors.add(column_name, " - decimal quantity not supported for the product") 
          elsif value.precision > 3
            errors.add(column_name, " - maximum 3 decimal positions") 
          end
        end
      end
    end
  end

  def allow_float_quantity? 
    return @allow_float_quantity unless @allow_float_quantity.nil?
    company = self.try(:shipx_customer) if self.respond_to?(:shipx_customer)
    company = self.current_user.try(:company) if company.blank? && self.respond_to?(:current_user)
    @allow_float_quantity = ConsignmentContent.allow_float_quantity?(send(:unit_type),company)
  end
end
