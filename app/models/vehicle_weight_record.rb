class VehicleWeightRecord < ActiveRecord::Base
#  stampable
 belongs_to            :transport_order
 belongs_to            :weight_recorded_at_facility, :class_name => 'Facility'

 validate              :weight_recorded_at_facility_attributes, :on => :create
 validates_presence_of :gross_weight, :gross_weight_measure, :gross_weight_time,
                       :if => Proc.new { |v| v.is_gross_weight == 'true' }, :on => :create
 validates_presence_of :tare_weight, :tare_weight_measure, :tare_weight_time,
                       :if => Proc.new { |v| v.is_gross_weight != 'true' }, :on => :create

 validates_presence_of :transport_order_id
 attr_accessor         :is_gross_weight, :weight, :weight_measure,
											 :weight_time, :vehicle_number, :reported_by,
                       :current_user_id

 def self.build_record(params)
   if params.present?
     v = VehicleWeightRecord.where(:transport_order_id => params[:transport_order_id],
                                   :weight_recorded_at_facility_id => params[:weight_recorded_at_facility_id]).last
     if params[:is_gross_weight] == 'true'
       if v && v.has_only_tare_weight_recorded?
       else
         v = VehicleWeightRecord.new(params)
       end
       v.gross_weight = params[:weight]
       v.gross_weight_measure = params[:weight_measure]
       v.gross_weight_time = params[:weight_time]
       v.gross_weight_reported_by = params[:reported_by]
       v.gross_weight_recorded_by_id = params[:current_user_id]
     else
       if v && v.has_only_gross_weight_recorded?
       else
         v = VehicleWeightRecord.new(params)
       end
       v.tare_weight = params[:weight]
       v.tare_weight_measure = params[:weight_measure]
       v.tare_weight_time = params[:weight_time]
       v.tare_weight_reported_by = params[:reported_by]
       v.tare_weight_recorded_by_id = params[:current_user_id]
     end
     return v
   else
     VehicleWeightRecord.new # just in case
   end
 end

 def location
   weight_recorded_at_facility.full_name if weight_recorded_at_facility
 end

 def vehicle_number
   transport_order.pickup_vehicle_number if transport_order
 end

 def net_weight
   if gross_weight.present? && tare_weight.present?
     gross_weight_in_tonnes - tare_weight_in_tonnes
   end
 end

 def net_weight_string
   net_wt = net_weight
   net_wt.to_s + " #{Quote::TONNES}" if net_wt
 end

  Quote::ROAD_WEIGHT_MEASURES.each do |to_measure|
    define_method("gross_weight_in_#{to_measure.downcase}") {
      gross_weight.present? ? TranstechHelper.convert_weight(gross_weight_measure, gross_weight, to_measure) : 0.0
    }

    define_method("tare_weight_in_#{to_measure.downcase}") {
      tare_weight.present? ? TranstechHelper.convert_weight(tare_weight_measure, tare_weight, to_measure) : 0.0
    }
  end

 def has_only_tare_weight_recorded?
   has_tare_weight_recorded? && !has_gross_weight_recorded?
 end

 def has_only_gross_weight_recorded?
   has_gross_weight_recorded? && !has_tare_weight_recorded?
 end

 def has_tare_weight_recorded?
   !self.new_record? && tare_weight.present?
 end

 def has_gross_weight_recorded?
   !self.new_record? && gross_weight.present?
 end

 private

 def weight_recorded_at_facility_attributes
   if weight_recorded_at_facility.present?
     if weight_recorded_at_facility.company.tt? && !weight_recorded_at_facility.provides_weighing_service
			errors.add(:base, "Not a valid location")
		 end
   end
 end

end

# == Schema Information
#
# Table name: vehicle_weight_records
#
#  id                             :integer          not null, primary key
#  transport_order_id             :integer
#  weight_recorded_at_facility_id :integer
#  gross_weight                   :decimal(12, 3)
#  gross_weight_measure           :string(10)
#  gross_weight_time              :datetime
#  gross_weight_reported_by       :string(40)
#  gross_weight_recorded_by_id    :integer
#  tare_weight                    :decimal(12, 3)
#  tare_weight_measure            :string(10)
#  tare_weight_time               :datetime
#  tare_weight_reported_by        :string(40)
#  tare_weight_recorded_by_id     :integer
#  creator_id                     :integer
#  updater_id                     :integer
#  created_at                     :datetime
#  updated_at                     :datetime
#
# Indexes
#
#  index_vehicle_weight_records_on_transport_order_id  (transport_order_id)
#
