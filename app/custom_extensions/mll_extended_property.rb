class MllExtendedProperty

  def custom_lr_analytics_refs(lr)
    {analytics_custom_data: {payments: lr.payments.map{|p| {payment_method: p.payment_mode, payment_ref1: p.try(:ref1), payment_ref3: p.try(:ref3), payment_received_date: p.try(:payment_date), amount: p.try(:amount)}}}}
  end

 def ci_analytical_refs(ci)
    {
      analytics_ref5: Proc.new {|ci| ci.additional_ref_with_config.try(:[], "pallet").try(:[], "value")}
    }
  end

 def custom_lr_eta_extended_properties(lr)
   {automatic_eta_computation_required: true}
 end

 def custom_lr_pickup_eta_extended_properities(lr)
  {automatic_pickup_eta_computation_required: true}
 end

 def custom_trip_type_extended_property(trip) #need to add this on shipper level
  {extended_trip_type: "KUBER"}
 end
end
