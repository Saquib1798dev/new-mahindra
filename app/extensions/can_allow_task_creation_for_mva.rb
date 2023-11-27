class CanAllowTaskCreationForMva
 def self.can_allow_first_task_creation(attrs)
   return true
 end

  def self.validate_freight_charge_value(params)
    _called_for = params[:called_for].is_a?(Event) ? params[:called_for].eventable : params[:called_for]
     return false unless _called_for.is_a?(MarketVehicleAuth)
     return false unless params[:condition_attrs]["hire_amount"].present?
     hire_amount = params[:condition_attrs]["hire_amount"]
     return false if hire_amount.to_f <= 0
    _called_for.freight_charge.to_f > hire_amount.to_f
  end
end