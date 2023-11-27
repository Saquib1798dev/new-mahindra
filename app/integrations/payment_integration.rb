class PaymentIntegration

#  def self.route_name
#    nil
#  end

  def self.payment_tid_attrs
    []
  end

  def self.build_payment_tid_config
    config = Hash[payment_tid_attrs.map{|a| [a, ""]} ]
  end

  def self.callback
    # Implement in subclass
  end

  def restricted_tid_attrs
    []
  end

  def initialize(attrs)
    @tid = attrs[:tid] if attrs[:tid].present? && attrs[:tid].is_a?(PaymentTid)
    @config = @tid.config
  end
  
  def initiate_payment(payment)
    # Implement in subclass to initialize payment 
  end
  
  
  def check_status(payment)
    # Implement in subclass to check payment status
  end
  
  
  def callback
    # implement in subclass to process callback 
  end

  def cancel_initiated?(payment)
    #override by subclass
    false
  end

  def cancel_initiated!(payment)
    raise "Cancelation is not supported"
    #implement in subclass process cancelation of initiated payment
  end

  def payment_status(pg_status)
    self.class.respond_to?(:payment_status) ?  self.class.payment_status(pg_status) : Payment::STATUS_INITIATED
  end

end

class PaymentIntegration::Factory
  def self.create(obj)
    case 
    when obj.is_a?(PaymentTid)
      raise "No impl class configured" unless obj.impl_class.present?
      klass_name = obj.impl_class
    else 
      klass_name = nil
    end
    raise "Impl class not configured" unless klass_name.present?
    klass = TranstechHelper.get_class(klass_name)
    raise "Impl Class not available" if klass.blank?
    return klass.new({tid: obj})
  end
end

# Attempting to create dynamic routing. But we also need to inject same in payments controller
#class PaymentIntegration::Routes
#  def self.routes router
#    #PaymentIntegration.descendants.each do 
#    #  return unless route_name.present?
#    #  router.post "integration/payments/#{route_name}", to: "payments#callback_#{route_name}"
#    #end
#    return unless Rails.application.config.payment_integration.callback_routes.present?
#    Rails.applciation.config.payment_integration.callback_routes.each do |route_name, class_name|
#      router.post "integration/payments/callback_#{route_name}"
#    end
#  end
#end
