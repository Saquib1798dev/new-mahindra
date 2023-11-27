class LaneService < ActiveRecord::Base
  belongs_to            :lane, inverse_of: :lane_services
  belongs_to            :provided_service_option
  belongs_to            :service_option
  has_many              :rating_rules,  :dependent => :destroy
  has_many              :contracts,     :through => :rating_rules
  has_many              :lane_truck_types, :dependent => :destroy
  before_validation     :set_service_option_id_if_empty
  # validate            :service_option_matches_with_that_of_provided_service_option
  validates_presence_of :service_option_id, :provided_service_option_id
  attr_accessor         :is_new_record, :is_subscribed, :delete_via_import
  delegate              :is_contract_lane?, to: :lane

  audited associated_with: :lane, allow_mass_assignment: true

  accepts_nested_attributes_for :lane_truck_types, :allow_destroy => true

  def is_full_load_service?
    # provided_service_option.is_full_load_service?
    service_option.is_full_load_service?
  end

  def name
    provided_service_option.try(:name)
    #service_option.full_name
  end

  def lane_service_name
    lane.present? ? lane.name.to_s + " - " + name.to_s :  "-"
  end

  def lane_truck_type_for(truck_category_id)
    truck_category_id.presence &&
      lane_truck_types.detect { |ltt| ltt.truck_category_id == truck_category_id }
  end

  def transit_time_for(truck_category_id, called_for=nil)
    # typically called_for is an LR or Challan
    # There is one scenario in which we call it for Manifest (Trip Sch Perf Report)

    #returns [transit_days, transit_hours]
    ext_days, ext_hours = call_transit_time_extension(truck_category_id, called_for) if lane&.transit_time_extended?
    ext_days, ext_hours = [ext_days, ext_hours].map(&:to_i)
    ext_hours = ext_days > 0 ? 0 : ext_hours #Only one of them should be non-zero. if transit days present, hours ignored
    return [ext_days, ext_hours] if ext_days > 0 || ext_hours > 0

    obj = lane_truck_type_for(truck_category_id).presence || self
    [obj.transit_days.to_i, obj.transit_hours.to_i]
  end

  def service_option_matches_with_that_of_provided_service_option
    if service_option_id != provided_service_option.service_option_id
      errors.add(:base, "Service Option ids don't match for this lane service")
    end
  end

  def set_service_option_id_if_empty
    if service_option_id.blank? && provided_service_option.present?
      self.service_option_id = provided_service_option.service_option_id
    end
  end

  def update_truck_type_transit_time(params)
    _params = params[:lane_truck_types_attributes]
    #flag              = true
    LaneTruckType.transaction do
       values = params[:lane_truck_types_attributes].values.map { |val| val["truck_category_id"] }
        raise ShipxException.new("Duplicate Truck Category", self)  unless values.count == values.uniq.count
      _params.each do |key, value|
        tc_id = value['truck_category_id']
        lane_truck_type = self.lane_truck_types.where(truck_category_id: tc_id.to_i).last
        if lane_truck_type.blank?
          ln_truck_type = self.lane_truck_types.new(value)
          ln_truck_type.save!
        else
          lane_truck_type.update_attributes!(value)
        end
      end
    end
  end
=begin
#  def find_rating_rules(charge_type, facility_category_id, contract_ids)
#    selected_rules = rating_rules.where(:charge_type => charge_type, :contract_id => contract_ids).
#                                  where('facility_category_id = ? OR facility_category_id IS ?', facility_category_id, nil).all
#    # It's shameful that I still don't know how to sort an array with nil values
#    rules = selected_rules.select { |r| r.facility_category_id.present? } +
#            selected_rules.select { |r| r.facility_category_id.blank? }
#    rules
#  end
=end

  def update_or_delete_lane_service
    lane_service = self.class.find_by_id(read_attribute(:id))
    return nil if lane_service.blank?
    delete_via_import.present? ? lane_service.destroy : lane_service.update_attributes(transit_days: attributes['transit_days'], transit_hours: attributes['transit_hours'])
  end

  private

  def call_transit_time_extension(truck_category_id, called_for)
    return [] unless lane&.transit_time_extended?

    # Extension should return an array -- [transit_days, transit_hours]
    ret = ExtensionManager.call_extension(:extended_transit_time,
                                          lane.participants,
                                          { lane: lane, called_for: called_for,
                                            truck_category_id: truck_category_id, lane_service: self })

    [ret].flatten.presence || []
  end
end

# == Schema Information
#
# Table name: lane_services
#
#  id                         :integer          not null, primary key
#  lane_id                    :integer
#  provided_service_option_id :integer
#  created_at                 :datetime
#  updated_at                 :datetime
#  transit_days               :integer
#  service_option_id          :integer
#  transit_hours              :integer
#
# Indexes
#
#  index_lane_services_on_lane_id  (lane_id)
#
