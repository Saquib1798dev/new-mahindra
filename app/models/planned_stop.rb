class PlannedStop < ActiveRecord::Base
  # stampable
  ORIGIN_STOP_SEQUENCE = 0
  DESTINATION_STOP_SEQUENCE = 99999
  MIN_THRESHOLD_FOR_CHANGE = 1.minute

  belongs_to :manifest
  belongs_to :facility
  belongs_to :stop_sequence

  validates_uniqueness_of     :sequence, :scope => [:manifest_id], :on => :create,
                              :message => '^Stop already planned for manifest'

  scope :visible, -> { where(visible: true) }
  scope :sequential, -> { order(:sequence) }
  scope :intermediate, -> {
    where('sequence > ? AND sequence < ?', ORIGIN_STOP_SEQUENCE, DESTINATION_STOP_SEQUENCE)
  }
  scope :crossed, -> { where(visible: false) }
  scope :previous_stop, ->(ps_id, m_id) {
    where('id < ? AND manifest_id = ?', ps_id, m_id).order('id DESC')
  }

  def previous_stop(manifest_id)
    PlannedStop.previous_stop(self.id, manifest_id).first
  end

  def self.next
    sequential.first
  end

  def self.last
    sequential.last
  end

  def mark_available
    self.dispatch_pending = true unless destination?
    self.unload_pending = true unless origin?
    save!
  end

   def mark_not_available
    self.dispatch_pending = false unless destination?
    self.unload_pending = false unless origin?
    save!
  end

  def dispatch(dispatch_time)
    mark_as_done(dispatch_time)
  end

  def close!
    self.visible = false 
    save!
  end

  def origin?
    sequence == ORIGIN_STOP_SEQUENCE
  end

  def destination?
    sequence == DESTINATION_STOP_SEQUENCE
  end

  def distance_to_next_stop
    return 0 if destination?
    # Not getting correct output from next_stop. So, writing own here. TODO Will need to check this
    _next_stop = PlannedStop.where(manifest_id: manifest_id, visible: true).where("sequence > ?" , sequence).order(:sequence).first
    
    source_lat = facility.try(:lat)
    source_lng = facility.try(:lng)
    destination_lat = _next_stop.try(:facility).try(:lat)
    destination_lng = _next_stop.try(:facility).try(:lng)

    if source_lat.present? && source_lng.present? &&  destination_lat.present? && destination_lng.present?
      source_loc = ShipX::GeoVector.new({lat: source_lat, lng: source_lng})
      destination_loc = ShipX::GeoVector.new({lat: destination_lat, lng: destination_lng})
      distance = ShipX::GeoArc.new(source_loc, destination_loc).length.to_f.round(4)
    else
      nil
    end
  end

    
  def next_stop
    next_stops.first
  end

  def next_stops
    PlannedStop.where(manifest_id: manifest_id).visible.sequential
  end

  def is_scan_complete?
    is_scan_complete == true
  end

  def skippable?
    visible?  && !origin? && !destination? && !is_skipped?
     manifest.unloadable_manifest_lrs_count_at([facility_id]).zero?
  end

  def dispatchable?(sp_facility_ids=[])
    dispatch_pending? && 
      (sp_facility_ids.blank? || sp_facility_ids.include?(service_provider_facility_id)) && 
      (!unload_pending? || manifest.unloadable_manifest_lrs_count_at([facility_id]).zero?)
  end

  def unloadable?(sp_facility_ids=[])
    unload_pending? && 
      (sp_facility_ids.blank? || sp_facility_ids.include?(service_provider_facility_id))
  end

  def skip
    PlannedStop.transaction do
      self.is_skipped = true
      self.dispatch_pending = false
      self.unload_pending = false
      self.visible = false
      save!
      process_next_stop if line_haul? && manifest.dispatched?
    end
  end

  def mark_as_done(dispatch_time=nil)
    PlannedStop.transaction do 
      self.dispatch_pending = false
      self.unload_pending = false
      self.visible = false
      self.act_departure_time = dispatch_time
      save!
      process_next_stop if line_haul?
    end
  end

  def stop_required?
    return false unless visible?
    pickup_point? || destination? || # needed to stop if it is a pick up point or destination
      facility_id.blank? || manually_added_stop? || manifest.has_drop_at?(facility_id)  # need to stop if there is a drop
  end

  def process_next_stop
    next_stop.tap do |_next|
      return unless _next.present?
      _next.stop_required? ? _next.mark_available : _next.skip
    end
  end

  def mark_initial_availability
    line_haul? ? process_next_stop : process_stops_for_non_line_haul
  end

  def line_haul?
    manifest.try(:line_haul?)
  end

  def process_stops_for_non_line_haul
    next_stops.map do |_next|
      _next.dispatch_pending = true if _next.pickup_point?
      _next.unload_pending = true if _next.drop_point?
      _next.save! if _next.changes.present?
    end
  end

  def pickup_point?
    !destination? && (origin? || manually_added_stop? || stop_sequence.try(:is_pickup_point?))
  end

  def drop_point?
    !origin? && (destination? || manually_added_stop? || stop_sequence.try(:is_drop_point?))
  end

  def record_act_arrival_time(time)
    self.update_attributes(act_arrival_time: time)
  end

  def record_act_gate_in_time(time)
    self.update_attributes(act_gate_in_time: time)
  end

  def record_act_gate_out_time(time)
    self.update_attributes(act_gate_out_time: time)
  end

  def record_act_departure_time(time)
    self.update_attributes(act_departure_time: time)
  end

  def set_dispatch_weight_volume_and_chargeable_weight(wt, vol, c_wt)
    self.update_attributes(d_weight: wt, d_volume: vol, d_chargeable_weight: c_wt)
  end

  def dock_list
    dock_list = Location.where(facility_id: [self.facility_id, self.service_provider_facility_id], is_shipping_dock: true)
  end

  def available_dock_list
    dock_list.select{ |l| l.dock_record.try(:status) != DockRecord::DOCK_IN}.map{|l| [l.name]}.compact.uniq
  end

  def update_delivery_delay_reason_for_stop(category_id, type)
    case type
    when "dispatch"
      self.update_attributes(departure_delay_reason_id: category_id,
                             departure_delay_reason_text: CategoryCode.find_by_id(category_id).try(:name))
    when "unload"
      self.update_attributes(arrival_delay_reason_id: category_id,
                             arrival_delay_reason_text: CategoryCode.find_by_id(category_id).try(:name))
    when "dock"
      self.update_attributes(dock_delay_reason_id: category_id,
                             dock_delay_reason_text: CategoryCode.find_by_id(category_id).try(:name))
    end
  end

  def tolerance_time(schedule_code)
    return 0 unless schedule_code.present?
    lane= manifest.lane
    if stop_sequence_id.nil? && sequence == ORIGIN_STOP_SEQUENCE
      ss = lane.stop_schedules.where(stop_type: StopSchedule::ORIGIN, schedule_code: schedule_code).first
    elsif stop_sequence_id.nil? && sequence == DESTINATION_STOP_SEQUENCE 
      ss = lane.stop_schedules.where(stop_type: StopSchedule::DESTINATION, schedule_code: schedule_code).last
    elsif stop_sequence_id.present?
      ss = lane.stop_schedules.where(stop_id: stop_sequence_id, schedule_code: schedule_code).last
    end
    ss.try(:tolerance_time).to_i
  end

  def upcoming_stops
    _stops = PlannedStop.where(manifest_id: manifest_id).select{|ps| ps.sequence > self.sequence }
  end

  def update_curr_time_attr(type, delay_in_minutes, is_future_stop)
    return unless is_future_stop || type == Manifest::ARRIVAL_DELAY

    tolerance = tolerance_time(manifest.try(:schedule_code)).to_i.minutes
    if curr_arrival_time.present?
      updated_arr_time   = curr_arrival_time + delay_in_minutes.minutes
      arr_time           = exp_arrival_time.present? && updated_arr_time <= exp_arrival_time + tolerance ? exp_arrival_time : updated_arr_time
    end

    if curr_dock_time.present?
      updated_dock_time  = curr_dock_time + delay_in_minutes.minutes
      dock_time          = exp_dock_time.present? && updated_dock_time <= exp_dock_time + tolerance ? exp_dock_time : updated_dock_time
    end

    if curr_departure_time.present?
      updated_dept_time  = curr_departure_time + delay_in_minutes.minutes
      dept_time          = exp_departure_time.present? && updated_dept_time <= exp_departure_time + tolerance ? exp_departure_time : updated_dept_time
    end

    upd_attrs = {}
    upd_attrs[:curr_arrival_time] = arr_time if arr_time.present? && is_future_stop && (curr_arrival_time - arr_time).abs > MIN_THRESHOLD_FOR_CHANGE
    upd_attrs[:curr_dock_time] = dock_time if dock_time.present? && (curr_dock_time - dock_time).abs > MIN_THRESHOLD_FOR_CHANGE
    upd_attrs[:curr_departure_time] = dept_time if dept_time.present? && (curr_departure_time - dept_time).abs > MIN_THRESHOLD_FOR_CHANGE

    self.update_attributes!(upd_attrs) if upd_attrs.present?

  end

  def can_update_curr_time_attrs?(delay_type)
    case delay_type
    when Manifest::ARRIVAL_DELAY
      act_dock_time.nil? && act_departure_time.nil?
    when Manifest::DOCK_DELAY
      act_departure_time.nil?
    else
      next_stop.present? && next_stop.act_arrival_time.nil? &&
        next_stop.act_dock_time.nil? && next_stop.act_departure_time.nil?
    end
  end

  def expected_dispatch_time(schedule_code)
    return nil unless curr_departure_time.present?
    curr_departure_time + tolerance_time(schedule_code).to_i.minutes
  end

  def delayed_arrival?(schedule_code)
    return false unless curr_arrival_time.present? && act_arrival_time.present?
    curr_arrival_time + tolerance_time(schedule_code).to_i.minutes < act_arrival_time
  end

  def requires_dispatch_delay_reason?(schedule_code)
    return arrival_delay_reason_id.blank? if delayed_arrival?(schedule_code)
    exp_time = expected_dispatch_time(schedule_code)
    exp_time.present? && exp_time < Time.current
  end

  def update_stop_curr_arrival_depart_time(new_eta, unloading_hours)
    self.update_attributes(curr_arrival_time:   new_eta.presence || self.curr_arrival_time,
                           curr_departure_time: (new_eta + unloading_hours.try(:hours)).presence || self.curr_departure_time)
  end

  def update_stop_exp_and_curr_arrival_depart_time(eta, unloading_hours)
    return unless eta.present?

    PlannedStop.transaction do
    if curr_arrival_time.present? || curr_departure_time.present?
    self.update_attributes!(exp_arrival_time:    eta,
                            exp_departure_time:  eta + unloading_hours.try(:hours)
                           )
    else
    self.update_attributes!(exp_arrival_time:    eta,
                            exp_departure_time:  eta + unloading_hours.try(:hours),
                            curr_arrival_time:   eta,
                            curr_departure_time: eta + unloading_hours.try(:hours)
                           )

    end
    end
  end

  def update_curr_arrival_time(eta)
    return unless eta.present?
    PlannedStop.transaction do
      self.update_attributes!(curr_arrival_time: eta)
    end
  end

  def has_schedule?
    curr_arrival_time.present? || curr_dock_time.present? || curr_departure_time.present?
  end

  def require_curr_arrival_time_revision?(new_arrival_eta)
    return false if curr_arrival_time.blank? || new_arrival_eta.blank?
    tolerance = tolerance_time(manifest.try(:schedule_code)).to_i.minutes
    arr_time = exp_arrival_time.present? && new_arrival_eta <= exp_arrival_time + tolerance ? exp_arrival_time : new_arrival_eta
    arr_time.present? && (curr_arrival_time - arr_time).abs > MIN_THRESHOLD_FOR_CHANGE
  end

  def require_curr_arrival_time_advance?(new_arrival_eta)
    return false if curr_arrival_time.blank? || new_arrival_eta.blank?
    tolerance = tolerance_time(manifest.try(:schedule_code)).to_i.minutes
    arr_time = exp_arrival_time.present? && new_arrival_eta < exp_arrival_time - tolerance ? new_arrival_eta : curr_arrival_time
    arr_time.present? && (curr_arrival_time - arr_time).abs > MIN_THRESHOLD_FOR_CHANGE
  end
end

# == Schema Information
#
# Table name: planned_stops
#
#  id                           :integer          not null, primary key
#  manifest_id                  :integer
#  sequence                     :integer
#  facility_id                  :integer
#  service_provider_facility_id :integer
#  visible                      :boolean          default(TRUE)
#  stop_sequence_id             :integer
#  dispatch_pending             :boolean          default(FALSE)
#  unload_pending               :boolean          default(FALSE)
#  exp_arrival_time             :datetime
#  act_arrival_time             :datetime
#  exp_departure_time           :datetime
#  act_departure_time           :datetime
#  creator_id                   :integer
#  updater_id                   :integer
#  created_at                   :datetime
#  updated_at                   :datetime
#  unloaded_at                  :datetime
#  dispatch_at                  :datetime
#  weight_utilized              :decimal(12, 3)
#  volume_utilized              :decimal(12, 3)
#  chargable_weight_utilized    :decimal(12, 3)
#  act_dock_time                :datetime
#  exp_dock_time                :datetime
#  curr_arrival_time            :datetime
#  curr_dock_time               :datetime
#  curr_departure_time          :datetime
#  dock_number                  :string(255)
#  d_weight                     :decimal(12, 3)
#  d_volume                     :decimal(12, 3)
#  d_chargeable_weight          :decimal(12, 3)
#  arrival_delay_reason_id      :integer
#  dock_delay_reason_id         :integer
#  departure_delay_reason_id    :integer
#  arrival_delay_reason_text    :string(255)
#  dock_delay_reason_text       :string(255)
#  departure_delay_reason_text  :string(255)
#  manually_added_stop          :boolean          default(FALSE)
#  is_skipped                   :boolean
#  act_gate_in_time             :datetime
#  act_gate_out_time            :datetime
#  act_dock_out_time            :datetime
#  unload_notes                 :string(255)
#
# Indexes
#
#  index_planned_stops_on_manifest_id  (manifest_id)
#
