module ExtendedProperties
  extend ActiveSupport::Concern

# To use this, please include this module in model and add add macro like
# extend_properties_with   :<extension_point_name>, default: {foo: 1, bar:  Proc.new{|l| l.an_existing_method}, baz: :another_existing_method }, participants: Proc.new{|l| l.participants}
# This will add three methods to class it is included- foo, bar and baz. Default
# value of these methods will be as per default configuration above unless
# it is extended as per ExtensionManager with <extension_point_name>.
# Proc/method for participants is always computed on self


  TRUCKS                          = "Trucks"
  PARCEL_WEIGHT_LIMIT             = 5 # in tonnes
  ROAD                            = "ROAD"
  MODE                            = [ROAD]
  KGS                             = "Kgs"
  TONNES                          = "Tonnes"
  LBS                             = "Lbs"
  CFT                             = "CFT"
  CBM                             = "CBM"
  CUDM                            = "CUDM"
  CANCELED                        = "CANCELED"
  CONSOLIDATED                    = "CONSOLIDATED"
  CONSIGNMENTS_CREATED            = "CONSIGNMENTS_CREATED"
  PROCESSING                      = 'PROCESSING'
  PROCESSED                       = 'PROCESSED'
  CLOSED                          = 'CLOSED'
  PROMPT_TEXT                     = "City, State"
  PICKUP_PROMPT_TEXT              = "Enter pincode or area"
  PREPAID                         = "prepaid"
  TO_PAY                          = "to_pay"
  CREDIT_CONSIGNOR                = "to_bill-_consignor"
  CREDIT_CONSIGNEE                = "to_bill-_consignee"
  TO_BILL                         = "to_bill"
  PAYMENT_MODE                    = [PREPAID, "collect", TO_PAY, TO_BILL]
  ROAD_WEIGHT_MEASURES            = [TONNES, KGS, LBS]
  ROAD_VOLUME_MEASURES            = [CFT, CBM, CUDM]
  CUBIC_DIM_MAP                   = {CBM => 'meters', CFT => 'feet', CUDM => 'dms'}
  ROAD_PRODUCT_CATEGORIES         = ["Commercial Goods", "Hazardous Goods", "Household Goods"]
  PICKUP_AND_DELIVERY_PREFERENCES = ["Door to Door", "Hub to Door", "Door to Hub", "Hub to Hub"]

  included do 
    def self.extend_properties_with(extension_point, **options)
      extension_point ||= "#{self.class.name.downcase}_extended_properties".to_sym
      self.const_set("DEFAULT_EXTENDED_PROPERTIES_#{extension_point.upcase}", options[:default])
      return unless self.const_get("DEFAULT_EXTENDED_PROPERTIES_#{extension_point.upcase}").present?

      define_method "extended_properties_for_#{extension_point}" do 
        return self.instance_variable_get("@extended_properties_#{extension_point}") if self.instance_variable_get("@extended_properties_#{extension_point}").present?
        resp = ExtensionManager.call_extension(extension_point, process(options[:participants]), self).presence || []
        extended_properties = resp.inject({}) {|h,r| h=r.merge(h) if r.is_a?(Hash); h }
        self.instance_variable_set("@extended_properties_#{extension_point}", self.class.const_get("DEFAULT_EXTENDED_PROPERTIES_#{extension_point.upcase}").merge(extended_properties))
      end

      self.const_get("DEFAULT_EXTENDED_PROPERTIES_#{extension_point.upcase}").keys.each do |key|
        define_method key do
          val = send("extended_properties_for_#{extension_point}")[key]
          process(val)
        end
      end
    end
  end

  private

  def process(a)
    case 
    when a.is_a?(Proc)
      a.call(self)
    when a.is_a?(Symbol) && self.respond_to?(a)
      self.send(a)
    else 
      a
    end
  end
end
