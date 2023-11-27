module ReportDrawer
  class ShipperShipmentReport
    attr_accessor :shipper_id, :number_of_shipments, :total_freight_charge, :total_number_of_items
  
    def initialize(shipper_id)
      @shipper_id = shipper_id
      @number_of_shipments = 0
      @total_freight_charge = 0.0
      @total_number_of_items = 0
    end

    def add(lr)
      @number_of_shipments = @number_of_shipments + 1
      @total_freight_charge = @total_freight_charge + lr.total_charge if lr.total_charge.present?
      @total_number_of_items = @total_number_of_items + lr.number_of_packages
    end

    def stats
      if @stats.blank?
        @stats = {:shipper_id           => @shipper_id,
                  :shipper_name         => Company.find_by_id(@shipper_id).try(:name) || 'OTHERS',
                  :number_of_shipments  => @number_of_shipments,
                  :total_freight_charge => @total_freight_charge.round(3),
                  :total_number_of_items => @total_number_of_items}
      end
      @stats
    end

  end
  
  class ShipmentsByCustomersReport
    attr_reader :stats, :csv_stats
    def initialize(report_hash)
      @stats = report_hash.map { |tid, r|  r.stats }
      ordered_keys = ['shipper_name', 'number_of_shipments', 'total_number_of_items', 'total_freight_charge']
      @record_class = ReportRecord.new(*ordered_keys.map(&:to_sym))
      @csv_stats = @stats.map { |s| s.delete(:shipper_id); @record_class.new(*s)}
    end

    def graph_data_for_total_freight_charge
      @stats.map { |s| s[:total_freight_charge] }
    end

    def graph_data_for_number_of_shipments
      @stats.map { |s| s[:number_of_shipments] }
    end

    def legend_for_number_of_shipments
      @stats.map { |s| "[" + s[:shipper_name].to_s + ", " + s[:number_of_shipments].to_s + "]"}
    end

    def legend_for_total_freight_charge
      @stats.map { |s| "[" + s[:shipper_name].to_s + ", " + s[:total_frieght_charge].to_s + "]"}
    end

    def title_for_total_freight_charge
      "Total Freight Charge"
    end

    def title_for_number_of_shipments
      "Number of Shipments"
    end
  end

  def self.all_columns
    Hash.new.tap do |hash|
      #A
      #B
      hash[:BILLABLE_WEIGHT]                                 = {default: "actual_chargeable_weight", preload: :request}
      #C
      hash[:CONSIGNOR_FACILITY_NAME]                         = {default: "consignor_address.name", preload: :consignor_address}
      hash[:CONSIGNEE_FACILITY_NAME]                         = {default: "consignee_address.name", preload: :consignee_address}
      #D
      hash[:DELIVERY_DATE]                                   = {default: "delivered_at"}
      hash[:DESTINATION]                                     = {default: "consignee_city_and_state"}
      hash[:DISPATCH_DATE]                                   = {default: "dispatch_date"}
      #E
      #F
      #G
      #H
      #I
      #J
      #K
      #L
      #M
      #N
      hash[:NUMBER]                                          = {default: "number"}
      #O
      hash[:ORIGIN]                                          = {default: "consignor_city_and_state"}
      #P
      #Q
      #R
      hash[:REQUESTABLE_NUMBER]                              = {default: "requestable.number"}
      #S
      #T
      hash[:TRIP_CLOSED_DATE]                                = {default: "delivered_at"}
      #U
      #V
      hash[:VEHICLE_NUMBER]                                  = {default: "vehicle.registration_number", preload: :vehicle}
      hash[:VEHICLE_TYPE]                                    = {default: "truck_category.name", attached_vehicle_order: "attached_vehicle.truck_category.name", 
                                                                trip_order: "manifest.truck_category.name", preload: :truck_category}
      hash[:VEHICLE_UTILIZATION_WEIGHT_UTILIZED_PERCENTAGE]  = {default: "vehicle_utilization.weight_utilized_percentage", preload: :vehicle_utilization}
      hash[:VEHICLE_UTILIZATION_CHARGABLE_WEIGHT_UTILIZED_PERCENTAGE]  = {default: "vehicle_utilization.chargable_weight_utilized_percentage", preload: :vehicle_utilization}
      hash[:VEHICLE_UTILIZATION_VOLUME_UTILIZED_PERCENTAGE]  = {default: "vehicle_utilization.volume_utilized_percentage", preload: :vehicle_utilization}
      hash[:VEHICLE_UTILIZATION_LANE_NAME]                   = {default: "vehicle_utilization.lane.name", preload: {:vehicle_utilization => :lane}}
      #W
      hash[:WEIGHT]                                          = {default: "actual_weight", preload: :request}
      hash[:WEIGHT_UOM]                                      = {default: "actual_weight_measure", preload: :request}
      #X
      #Y
      #Z
    end
  end

  def self.constant_find_by(model, value)
    model.constants.find{ |name| model.const_get(name) == value }
  end
end
