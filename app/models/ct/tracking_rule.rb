class Ct::TrackingRule < ActiveRecord::Base
  belongs_to :company
  belongs_to :task_type, class_name: 'Ct::TaskType'
  belongs_to :service_option, class_name: 'ProvidedServiceOption'
  belongs_to :customer, class_name: 'Company'
  belongs_to :transporter, class_name: 'Company'
  belongs_to :origin_city, class_name: 'City'
  belongs_to :destination_city, class_name: 'City'
  has_many :tasks, class_name: 'Ct::Task', dependent: :destroy

  LR = 'LR'
  TRIP = 'Trip'
  OBJECT_TYPES = [LR, TRIP]

  FREQ_DAY = 'Day'
  FREQ_HOUR = 'Hour'
  FREQ_MINUTE = 'Minute'
  FREQUENCY_UOM_LIST = [FREQ_DAY, FREQ_HOUR, FREQ_MINUTE]

  GPS_TRACKED_YES = 'yes'
  GPS_TRACKED_NO = 'no'
  GPS_TRACKED_BOTH = 'both'
  GPS_TRACKED_OPTIONS = [GPS_TRACKED_YES, GPS_TRACKED_NO, GPS_TRACKED_BOTH]

  TRIP_TYPE_PICKUP = 'pickup'
  TRIP_TYPE_LINEHAUL = 'line_haul'
  TRIP_TYPE_DELIVERY = 'delivery'
  TRIP_TYPE_OUTSOURCED_DELIVERY = 'outsourced_delivery'
  TRIP_TYPE_OPTIONS = [TRIP_TYPE_PICKUP, TRIP_TYPE_LINEHAUL, TRIP_TYPE_DELIVERY, TRIP_TYPE_OUTSOURCED_DELIVERY]

  validates_inclusion_of :object_type, in: OBJECT_TYPES
  validates_presence_of :company_id, :object_type, :rule_priority
  validates_numericality_of :min_transit_days, only_integer: true, greater_than: 0, allow_blank: true
  validates_inclusion_of :gps_tracked, in: GPS_TRACKED_OPTIONS
  validates_presence_of :frequency_uom, :frequency_units, unless: Proc.new {|t| t.task_type_id.blank?}
  validates_inclusion_of :frequency_uom, in: FREQUENCY_UOM_LIST, unless: Proc.new {|t| t.task_type_id.blank?}
  validates_numericality_of :frequency_units, only_integer: true, greater_than: 0, unless: Proc.new {|t| t.task_type_id.blank?}
  validates_numericality_of :frequency_units, greater_than_or_equal_to: 15, if: :track_by_minutes?, message: "should be minimum 15 minutes"
  validates_inclusion_of :trip_type, in: TRIP_TYPE_OPTIONS, allow_blank: true

  def self.find_best_match(obj, only_manual=false)
    rules = Ct::TrackingRule.where(active: true,
                                   company_id: obj.service_provider_id,
                                   object_type: obj.is_a?(Lr) ? LR : TRIP)
    return nil if rules.count.zero?

    customer_id, transporter_id, origin_city_id, destination_city_id,
    service_option_id, transit_days, is_gps_tracked = fetch_object_params_for_tracking_rules(obj)
    rules = rules.map { |rule|
      rule_selected = true
      rule_score = 0
      rule_selected &&= rule.customer_id.blank? || (rule.customer_id == customer_id && !!(rule_score += 1))
      rule_selected &&= rule.transporter_id.blank? || (rule.transporter_id == transporter_id && !!(rule_score += 1))
      rule_selected &&= rule.origin_city_id.blank? || (rule.origin_city_id == origin_city_id && !!(rule_score += 1))
      rule_selected &&= rule.destination_city_id.blank? || (rule.destination_city_id == destination_city_id && !!(rule_score += 1))
      rule_selected &&= rule.service_option_id.blank? || (rule.service_option_id == service_option_id && !!(rule_score += 1))
      rule_selected &&= rule.min_transit_days.blank? || (rule.min_transit_days <= transit_days && !!(rule_score += 1))
      rule_selected &&= rule.gps_tracked.eql?(GPS_TRACKED_BOTH) || ((rule.gps_tracked.eql?(GPS_TRACKED_YES) && is_gps_tracked || rule.gps_tracked.eql?(GPS_TRACKED_NO) && !is_gps_tracked) && !!(rule_score += 1))
      rule_selected &&= (rule.trip_type.blank? || obj.is_a?(Lr)) || (obj.send(rule.trip_type + "?") && !!(rule_score += 1))
      [rule, rule_selected, rule_score]
    }.select { |r| r[1] }

    rules = rules.select { |r| r[0].manual_tracking? } if only_manual
    rules.sort_by { |r| [r[2], -r[0].rule_priority] }.last.try(:first)
  end

  def self.fetch_object_params_for_tracking_rules(obj)
    shipper, vhc, origin_city, destination_city, service_option_id =
      if obj.is_a?(Lr)
        [obj.shipper,
         obj.procurement_challans.try(:last),
         obj.serving_facility_at_origin.city,
         obj.serving_facility_at_destination.city,
         obj.provided_service_option.service_option_id]
      elsif obj.is_a?(Manifest)
        shippers = obj.lrs.map(&:shipper).sort_by(&:id).uniq
        [shippers.count.eql?(1) ? shippers.first : nil,
         obj.challan,
         obj.origin_facility.city,
         obj.final_destination_facility.city,
         obj.service_option_id]
      else
        raise ShipxException.new("Unsupported object type - only Lr and Manifest are supported")
      end

    stime, ftime = if obj.is_a?(Lr)
                     [obj.ready_for_pickup_at, obj.original_eta || obj.current_eta]
                   elsif obj.is_a?(Manifest)
                     [obj.pickup_expected_at, obj.original_eta || obj.current_eta]
                   end
    transit_days = stime.present? && ftime.present? ? ((ftime - stime)/86400).ceil : 0

    is_gps_tracked = vhc.try(:transport_order_extension).try(:gps_device_id).present? || false

    [shipper.try(:id),
     vhc.try(:service_provider).try(:id),
     City.find_by_name(origin_city).try(:id),
     City.find_by_name(destination_city).try(:id),
     service_option_id,
     transit_days,
     is_gps_tracked]
  end

  def tracking_window(valid_shifts, dispatch_time)
    start_time = tracking_due_at(dispatch_time)

    if track_by_hours?
      end_time = start_time + self.frequency_units.hour
    elsif track_by_minutes?
      end_time = start_time + self.frequency_units.minute
    else
      shift, start_time, end_time =
        Ct::Shift.earliest_shift(valid_shifts, start_time)
    end
    [start_time, end_time]
  end

  def track_by_hours?
    self.frequency_uom.eql?(FREQ_HOUR)
  end

  def track_by_minutes?
    self.frequency_uom.eql?(FREQ_MINUTE)
  end

  def tracking_due_at(dispatch_time)
    if track_by_hours?
      dispatch_time + self.frequency_units.hour
    elsif track_by_minutes?
      dispatch_time + self.frequency_units.minute
    else # FREQ_DAY
      (dispatch_time + self.frequency_units.days).beginning_of_day
    end
  end

  def deactivate!
    update_attribute(:active, false)
  end

  def manual_tracking?
    task_type.try(:manual_tracking?)
  end

  def gps_tracked?
    gps_tracked.eql?(GPS_TRACKED_BOTH) || gps_tracked.eql?(GPS_TRACKED_YES)
  end

  def gps_auto_tracking_required?
    gps_tracked? && task_type.try(:auto_track_required?)
  end
end

# == Schema Information
#
# Table name: ct_tracking_rules
#
#  id                  :integer          not null, primary key
#  company_id          :integer
#  object_type         :string(20)
#  customer_id         :integer
#  transporter_id      :integer
#  origin_city_id      :integer
#  destination_city_id :integer
#  service_option_id   :integer
#  min_transit_days    :integer
#  rule_priority       :integer
#  task_type_id        :integer
#  frequency_uom       :string(8)
#  frequency_units     :integer
#  created_at          :datetime
#  updated_at          :datetime
#  gps_tracked         :string(6)        default("both")
#  trip_type           :string(20)
#  active              :boolean          default(TRUE)
#
# Indexes
#
#  index_ct_tracking_rules_on_company_id  (company_id)
#
